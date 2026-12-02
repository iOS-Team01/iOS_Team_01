//
//  TheoryStudyViewModel.swift
//  Natyarambha
//
//  One lesson or test session, shown in the full-screen study cover. Its
//  screen swaps in place: lesson video, reading view, test overview, question,
//  review, and results. Also owns the lesson clock, the exam timer and the
//  read-aloud reader.
//

import SwiftUI
import Observation
import AVFoundation

@Observable
final class TheoryStudyViewModel {
    enum Kind { case lesson, quiz, exam }
    enum Screen { case lesson, reading, overview, question, review, result }
    enum Alert { case leave, submit }
    enum Overlay: Equatable {
        case completion
        case navigator
        case alert(Alert)
    }
    enum ReviewFilter { case attention, all }
    enum ResultTab { case summary, insights, answers }
    enum AnswerFilter { case all, incorrect, skipped }

    let catalog: TheoryCatalog
    let speech: SpeechReader

    private(set) var kind: Kind = .lesson
    var screen: Screen = .lesson
    var overlay: Overlay?
    /// Bumps when the screen changes, so views can replay the entrance.
    private(set) var screenToken = 0

    // MARK: Lesson
    private(set) var module: TheoryModule?
    var showAllChips = false
    var isPlaying = false { didSet { syncPlayer() } }
    var speed: Double = 1 { didSet { syncPlayer() } }
    private var positions: [String: Double] = [:]
    /// Real demonstration video for the module, when one is bundled.
    private(set) var player: AVPlayer?
    private var videoDuration: Double?

    /// Bundled demonstration videos (Resources/Videos) by module name.
    private static let lessonVideos: [String: (name: String, ext: String)] = [
        "Asamyuta Hastas": ("asamyuta_hastas", "mp4")
    ]

    // MARK: Test
    private(set) var title = ""
    private(set) var eyebrow = ""
    private(set) var ids: [Int] = []
    private(set) var context: QuizContext?
    var answers: [Int?] = []
    var checked: [Bool] = []
    var marked: [Bool] = []
    var index = 0

    // Exam
    private(set) var levelName = ""
    private(set) var totalSeconds = 0
    private(set) var endsAt: Date?
    var showTimer = true
    var hapticsOn = true
    var reviewFilter: ReviewFilter = .attention

    // Result
    private(set) var result: TheoryResult?
    private(set) var elapsedSeconds = 0
    var resultTab: ResultTab = .summary
    var answerFilter: AnswerFilter = .all
    var openAnswerIndex: Int?
    /// Animates the score ring from empty on first appearance.
    private(set) var ringRevealed = false

    private weak var host: TheoryStudyHost?
    private let progress: ProgressStore
    private let haptics: HapticPlaying
    private let sound: SoundPlaying
    private var lessonTask: Task<Void, Never>?
    private var examTask: Task<Void, Never>?

    init(catalog: TheoryCatalog, progress: ProgressStore, speech: SpeechReader,
         haptics: HapticPlaying, sound: SoundPlaying, host: TheoryStudyHost) {
        self.catalog = catalog
        self.progress = progress
        self.speech = speech
        self.haptics = haptics
        self.sound = sound
        self.host = host
    }

    // MARK: - Derived

    var questions: [TheoryQuestion] { ids.compactMap { catalog.questions.indices.contains($0) ? catalog.questions[$0] : nil } }
    var currentQuestion: TheoryQuestion? { questions.indices.contains(index) ? questions[index] : nil }
    var answeredCount: Int { answers.compactMap { $0 }.count }
    var markedCount: Int { marked.filter { $0 }.count }
    var isLastQuestion: Bool { index == ids.count - 1 }

    var examSecondsLeft: Int {
        guard let endsAt else { return 0 }
        return max(0, Int(ceil(endsAt.timeIntervalSinceNow)))
    }

    var section: TheorySection? { module.flatMap { catalog.section(of: $0) } }
    var nextModule: TheoryModule? { module.flatMap { catalog.next(after: $0) } }
    var isModuleDone: Bool { module.map(progress.isDone) ?? false }
    var isBookmarked: Bool { module.map { progress.bookmarkedModules.contains($0.id) } ?? false }

    private func isSectionComplete(_ s: TheorySection) -> Bool {
        s.modules.allSatisfy(progress.isDone)
    }

    var isSectionDone: Bool { section.map(isSectionComplete) ?? false }
    var sectionDoneCount: Int { section?.modules.filter(progress.isDone).count ?? 0 }

    // MARK: - Setup

    func showLesson(_ module: TheoryModule) {
        stopClocks()
        speech.stop()
        kind = .lesson
        self.module = module
        showAllChips = false
        isPlaying = false
        overlay = nil
        loadVideo(for: module)
        go(.lesson)
        startLessonClock()
    }

    /// Swaps in the module's real video, or clears it to use the placeholder clock.
    private func loadVideo(for module: TheoryModule) {
        player?.pause()
        player = nil
        videoDuration = nil
        guard let video = Self.lessonVideos[module.name],
              let url = Bundle.main.url(forResource: video.name, withExtension: video.ext) else { return }
        let asset = AVURLAsset(url: url)
        let player = AVPlayer(playerItem: AVPlayerItem(asset: asset))
        player.actionAtItemEnd = .pause
        if let saved = positions[module.id] {
            player.seek(to: CMTime(seconds: saved, preferredTimescale: 600))
        }
        self.player = player
        Task { [weak self] in
            guard let length = try? await asset.load(.duration), length.seconds.isFinite else { return }
            guard let self, self.player === player else { return }
            self.videoDuration = length.seconds
        }
    }

    /// Keeps the real player in step with play/pause and the speed button.
    private func syncPlayer() {
        guard let player else { return }
        if isPlaying {
            AudioSessionActivator.activate(.playback, mode: .moviePlayback)
            player.playImmediately(atRate: Float(speed))
        } else {
            player.pause()
        }
    }

    func configureQuiz(title: String, eyebrow: String, ids: [Int], context: QuizContext) {
        kind = .quiz
        self.title = title
        self.eyebrow = eyebrow
        self.ids = ids
        self.context = context
        resetAnswers()
        go(.overview)
    }

    func configureExam(levelName: String, ids: [Int], minutes: Int) {
        kind = .exam
        self.levelName = levelName
        self.ids = ids
        totalSeconds = minutes * 60
        endsAt = nil
        showTimer = true
        hapticsOn = true
        reviewFilter = .attention
        resetAnswers()
        go(.overview)
    }

    private func resetAnswers() {
        answers = Array(repeating: nil, count: ids.count)
        checked = Array(repeating: false, count: ids.count)
        marked = Array(repeating: false, count: ids.count)
        index = 0
        result = nil
        overlay = nil
        resultTab = .summary
        answerFilter = .all
        openAnswerIndex = nil
        ringRevealed = false
    }

    private func go(_ next: Screen) {
        screen = next
        screenToken += 1
    }

    // MARK: - Closing

    func close() {
        if kind == .exam, screen == .question || screen == .review {
            host?.studyPauseExam(self)
            return
        }
        if kind == .quiz, screen == .question, answers.contains(where: { $0 != nil }) {
            overlay = .alert(.leave)
            return
        }
        forceClose()
    }

    func forceClose() {
        speech.stop()
        overlay = nil
        stopClocks()
        isPlaying = false
        host?.studyClose()
    }

    func dismissOverlay() { overlay = nil }

    // MARK: - Lesson video

    var duration: Double {
        if player != nil { return videoDuration ?? 0 }
        return Double((module?.minutes ?? 1) * 60 + 12)
    }

    var position: Double {
        get { module.flatMap { positions[$0.id] } ?? 0 }
        set {
            guard let module else { return }
            let clamped = min(duration, max(0, newValue))
            positions[module.id] = clamped
            player?.seek(to: CMTime(seconds: clamped, preferredTimescale: 600),
                         toleranceBefore: .zero, toleranceAfter: .zero)
        }
    }

    func togglePlay() {
        if duration > 0, position >= duration - 0.05 { position = 0 }
        isPlaying.toggle()
    }

    func seek(toFraction fraction: Double) {
        position = min(1, max(0, fraction)) * duration
    }

    func skip(seconds: Double) {
        position += seconds
    }

    func cycleSpeed() {
        let list: [Double] = [1, 1.25, 1.5, 2, 0.75]
        let i = list.firstIndex(of: speed) ?? 0
        speed = list[(i + 1) % list.count]
    }

    private func startLessonClock() {
        lessonTask?.cancel()
        lessonTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(250))
                guard let self, self.kind == .lesson, self.isPlaying else { continue }
                // Real video: mirror the player's time instead of advancing a fake clock.
                if let player = self.player, let module = self.module {
                    let now = player.currentTime().seconds
                    if now.isFinite { self.positions[module.id] = now }
                    if self.duration > 0, now >= self.duration - 0.05 { self.isPlaying = false }
                    continue
                }
                var p = self.position + 0.25 * self.speed
                if p >= self.duration {
                    p = self.duration
                    self.isPlaying = false
                }
                self.position = p
            }
        }
    }

    func toggleBookmark() {
        guard let module else { return }
        let added = progress.toggleBookmark(module)
        host?.studyToast(added ? "Bookmarked" : "Bookmark removed")
    }

    func showMoreChips() { showAllChips = true }

    // MARK: - Reading

    func openReading() {
        isPlaying = false
        go(.reading)
    }

    func closeReading() {
        speech.stop()
        go(.lesson)
    }

    var lessonBlocks: [TheoryLessonBlock] { module.map(catalog.lesson(for:)) ?? [] }
    var keyTerms: [TheoryTerm]? { module.flatMap(catalog.terms(for:)) }
    var readingMinutes: Int { module.map(catalog.readingMinutes) ?? 1 }

    func toggleSpeech() {
        guard let module else { return }
        let blocks = lessonBlocks
        speech.toggle(lessonID: module.id, parts: {
            var parts: [(index: Int, text: String)] = [(-1, "\(module.name). \(module.headline).")]
            for (k, b) in blocks.enumerated() {
                parts.append((k, (b.heading.isEmpty ? "" : "\(b.heading). ") + b.body))
            }
            return parts
        }())
    }

    // MARK: - Completing a module

    func completeModule() {
        guard let module else { return }
        progress.completeModule(module)
        sound.chime()
        haptics.success()
        overlay = .completion
    }

    func undoComplete() {
        guard let module else { return }
        progress.uncompleteModule(module)
        overlay = nil
    }

    func continueToNextModule() {
        overlay = nil
        if let next = nextModule { showLesson(next) } else { forceClose() }
    }

    func openSectionTest() {
        overlay = nil
        guard let section else { return }
        guard isSectionComplete(section) else {
            host?.studyToast("Finish all modules to unlock this test")
            return
        }
        kind = .quiz
        title = "\(section.name) Test"
        eyebrow = "Section test · \(section.partName)"
        ids = catalog.testQuestions(section: section.id)
        context = .section(section)
        resetAnswers()
        go(.overview)
    }

    // MARK: - Test flow

    func beginTest() {
        index = 0
        if kind == .exam {
            endsAt = Date().addingTimeInterval(Double(totalSeconds))
            host?.studyExamStarted(self)
            startExamClock()
        }
        go(.question)
    }

    func pick(_ option: Int) {
        if kind == .quiz, checked.indices.contains(index), checked[index] { return }
        guard answers.indices.contains(index) else { return }
        answers[index] = option
        if kind == .exam && hapticsOn { haptics.tick() }
    }

    func toggleMark() {
        guard marked.indices.contains(index) else { return }
        marked[index].toggle()
    }

    /// Quiz: reveal whether the answer is right and why.
    func submitAnswer() {
        guard answers.indices.contains(index), answers[index] != nil else { return }
        checked[index] = true
        haptics.tick()
    }

    func nextQuestion() {
        if index < ids.count - 1 {
            index += 1
            screenToken += 1
        } else {
            finish()
        }
    }

    /// Exam: Next, Skip and Review & Submit on the last question.
    func advanceExam() {
        if index < ids.count - 1 {
            index += 1
            screenToken += 1
        } else {
            reviewFilter = .attention
            go(.review)
        }
    }

    func previousQuestion() {
        guard index > 0 else { return }
        index -= 1
        screenToken += 1
    }

    func jump(to question: Int) {
        overlay = nil
        index = question
        go(.question)
    }

    func showNavigator() { overlay = .navigator }

    func openReview() {
        overlay = nil
        reviewFilter = .attention
        go(.review)
    }

    func backToQuestions() { go(.question) }
    func requestSubmit() { overlay = .alert(.submit) }

    var unansweredCount: Int { ids.count - answeredCount }

    // MARK: - Finishing

    func finish() {
        guard !ids.isEmpty else { return }
        var correct = 0, wrong = 0, skipped = 0
        var groups: [Int: TheoryResult.GroupScore] = [:]
        for (k, q) in questions.enumerated() {
            let answer = answers.indices.contains(k) ? answers[k] : nil
            var g = groups[q.group] ?? .init()
            g.total += 1
            if answer == nil {
                skipped += 1
            } else if answer == q.answer {
                correct += 1
                g.correct += 1
            } else {
                wrong += 1
            }
            groups[q.group] = g
        }
        let percent = Int((Double(correct) / Double(ids.count) * 100).rounded())
        let passed = percent >= TheoryCatalog.passMark
        result = TheoryResult(correct: correct, wrong: wrong, skipped: skipped, percent: percent, passed: passed, groups: groups)
        if passed { recordPass() }
        if kind == .exam { elapsedSeconds = totalSeconds - examSecondsLeft }
        examTask?.cancel()
        overlay = nil
        resultTab = .summary
        answerFilter = .all
        openAnswerIndex = nil
        ringRevealed = false
        go(.result)
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(60))
            withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 1.1)) { self?.ringRevealed = true }
        }
    }

    private func recordPass() {
        switch kind {
        case .exam:
            progress.recordPassedTest(.exam, id: levelName)
        case .quiz:
            switch context {
            case .module(let m): progress.recordPassedTest(.module, id: m.id)
            case .section(let s): progress.recordPassedTest(.section, id: s.id)
            case .part(let p): progress.recordPassedTest(.part, id: String(p.number))
            case nil: break
            }
        case .lesson:
            break
        }
    }

    func retake() {
        if kind == .exam {
            host?.studyExamEnded()
            let keepTimer = showTimer, keepHaptics = hapticsOn
            configureExam(levelName: levelName, ids: ids, minutes: totalSeconds / 60)
            showTimer = keepTimer
            hapticsOn = keepHaptics
        } else {
            resetAnswers()
            go(.overview)
        }
    }

    var nextModuleAfterQuiz: TheoryModule? {
        guard kind == .quiz, case .module(let m) = context else { return nil }
        return catalog.next(after: m)
    }

    func revise(section id: String) {
        host?.studyRevise(sectionID: id)
    }

    // MARK: - Clocks

    func stopClocks() {
        lessonTask?.cancel()
        lessonTask = nil
        examTask?.cancel()
        examTask = nil
        isPlaying = false
    }

    /// Restarts the exam timer after returning to a paused test.
    func resumeClock() {
        if screen == .question || screen == .review { startExamClock() }
    }

    private func startExamClock() {
        examTask?.cancel()
        examTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                guard let self else { return }
                if self.examSecondsLeft <= 0, self.kind == .exam, self.screen != .result {
                    self.host?.studyToast("Time's up. Your test was submitted.")
                    self.finish()
                    return
                }
            }
        }
    }
}
