//
//  TheoryStudyCover.swift
//  Natyarambha
//
//  The full-screen cover that holds every lesson and test. Its screen swaps
//  in place, so Theory never stacks more than two pushed screens.
//

import SwiftUI

struct TheoryStudyCover: View {
    @Environment(\.palette) private var palette
    @Bindable var study: TheoryStudyViewModel

    var body: some View {
        ZStack {
            palette.bg.ignoresSafeArea()

            Group {
                switch study.screen {
                case .lesson: TheoryLessonView(study: study)
                case .reading: TheoryReadingView(study: study)
                case .overview: TheoryTestOverviewView(study: study)
                case .question: TheoryQuestionView(study: study)
                case .review: TheoryReviewView(study: study)
                case .result: TheoryResultView(study: study)
                }
            }
            .id(study.screen)
            .transition(.opacity)

            switch study.overlay {
            case .completion:
                TheoryCompletionSheet(study: study)
            case .navigator:
                TheoryNavigatorSheet(study: study)
            case .alert(let alert):
                TheoryAlertDialog(study: study, alert: alert)
            case nil:
                EmptyView()
            }
        }
        .animation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.45), value: study.overlay)
        .animation(.easeOut(duration: 0.25), value: study.screen)
    }
}
