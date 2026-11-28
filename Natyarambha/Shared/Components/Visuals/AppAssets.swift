//
//  AppAssets.swift
//  Natyarambha
//

import SwiftUI
import UIKit

/// Base64 embedded assets from the prototype HTML, ensuring pixel-perfect graphics
/// are always available regardless of asset catalog status.
public enum AppAssets {

    public static let bellBase64 = """
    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\
    AAA=
    """

    public static let ropeBraidBase64 = """
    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
    """

    public static let wovenTileBase64 = """
    /9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAYEBAUEBAYFBQUGBgYHCQ4JCQgICRINDQoOFRIWFhUSFBQX\
    GiEcFxgfGRQUHScdHyIjJSUlFhwpLCgkKyEkJST/2wBDAQYGBgkICREJCREkGBQYJCQkJCQkJCQkJCQk\
    JCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCQkJCT/wAARCAAoAKoDASIAAhEBAxEB/8QAHwAA\
    AQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEG\
    E1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZ\
    WmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJ\
    ytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcI\
    CQuL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLR\
    ChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaH\
    iImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP0\
    9fb3+Pn6/9oADAMBAAIRAxEAPwD5ptAWk2zOyJ2zWoLBJF3RsGU9GrcutHsoYv3qbG9Q3P61hzItnL/o\
    dxJyO3+FYp3PrPqzw65XqVLmCSD+IE9hVcSS7uTz7irscTJzLGzknOaiusMMBCfbGKZhUptLm/AYvlZ3\
    OxJ/2aUShAQjEN745qsGMBywyvpT9omOUDbfQjBNBhGr0S1Fa4cnnr9OtGxpBliF+nWpR+6AHlgD3pj5\
    PKr+VFy3B9WMIjU85OO9PNw2BtOQO1CAXQKbRvHcdKmNq1soOzGe5HWgcIzavHYrNOz53fKKUJHjO0H6\
    mnyo7Ajbn8KrwvJFKFVhzxt60GU207S1Jd3OFyD2xzTJEm6tyPTPJrSj0x/L3jHuagms5UY/Kcdc4oN5\
    4afLcghYsdqgr6LjmpJo5UwNpyfUdajZSc7FLH1HatHSbeC6+S4nMco7N3+lJsKMOb933M0xocFm59BS\
    GRxj5tyjjFdBeeHhGN8RynrWVJas0nlxj/gROBRc0q4SdP8ArchSKO5+4T757VI8TQjYqjI7mrNrouqW\
    zLLBEzgnoy9fxrX+1WJhddWt7i2nQfKNmdx9j0FFy6VK8ffXKzl2hkYHdUHkn/pp+VdNb6f/AGhKrRQl\
    Y+ykbx+NaP8AYCf88E/JqXNYp5S6msWRap4ofVQTcWYDAYLox/rWfDpMuolTAjoD3ft9K2vI0xk3yKAv\
    91+P1HFNjlsYM/Y75Ub+7vz+lI9CVNXtUldFaKP+y/3NzE0kZIBcjlaZqn9lLzbEXDHj5RhQfc1HqOt3\
    Cp5bTmRPZazbeS5t5hcC3URNyVl4D/TvR0MZV1B8kdfxJU0ea+BZVZ2I+4BjAoi0nUNNkWT7PI0P90jr\
    64NdXo+p6PdoAxEE54KS/Lz7Hp+tMv8AUL2DeuwrGOg4YYqbvodCwFKoueOr8jHlTSbmzE5lSJwcGE8P\
    n39ay2tWuMiKMiPt61LeGS8mDwxRtIDnci4x9TWnouqafBcpFqkDLz88kOSn4jqPwquZnNPlcuSenn3M\
    pfDmokCa3jIPUFTz9avxXAs4hDqtu9uMf61RuVz7kdPpXR3mqAln0mS1eEdDHyce/euc1G/muCwkZnZu\
    CNvB/Ci5pHCqn79J/wCRDJBFeANbQssR/iIwG/wqVPDkdziNVYORuxtz+tQ2L6lpL7vLzEf+WLjOR/Su\
    jg8R6Rc2vlvG1hPjnOWX8CKVyqcadRfvFZmCmk6voarMIhJbs3Qgcj2NSPcrq8hihgFsRx5DPlmPt/8A\
    WpdQupASlvcLKp+75dUz4dvGj864VkJG5VXr9Se3agmdOVJ8tPVduh0Fto22AyyWinBwTyoqjf2ejSRs\
    saskmeAAAc/WqdrruuaSixC5862HSOYbl/A/4GnSakmott/s4CZuT5bHb+R6UzZVadRcso2ZRluLu2RI\
    GvJ5LZTzFvxx/Wt3RJdIuGRVvRFIeNkyhAP6Uyw8LLc5lndRzxGDx+Jpmo+G1R9sYDHHUDgfSlcinQqw\
    fNFaeZ0N1Fe6eWNrGTGeRJGRtb8a5bVr6YsxuBMSeokAxUI0zU4OLRp8txhW4H4VZsVhhnUaoJC6HLb/\
    AJlotY2dSU/dceV9+hTtDq1oVuLfzLeM9FK53fge1ay+KtYVQpt7ckDHpWjPqelTxnFxCI+m3a+T6cVl\
    GXS8nAYj/dpbijh0vts4uK4luDmSR3b3NWo7FpeQQvtzmiit2j5GheSu2aGmtFDMonwpHG48j8+1dhBB\
    ZXaKXmthuGMkjJoorOR9LgWl0M268NPIX+zLznALHH41mG1uNKYJfbnhY4yr5x9QDRRUnViqcYxVSOjO\
    hsZrG6hEcbwkAYAwox+Y/pVW+0eCWMkSofZQP6UUUXKptTiuZFH/AIRq8CeZGFjA5A3YLfj2q1plzaWU\
    w+0jy5QefMG7/Ae60UVLH7OMHeKNS8vbK5JU3Nqu7+FGB/XrVIeH4riIlpBESMA4yAKKKaNJPmWqKPkN\
    o823H2mJTw6ECtUa1bzQ/vbXUGYdAoGM/U9qKKZl8Ow23Glynzb0vCTn5JFI59yOtVb86OpEsFxbxuOh\
    SUA5ooqktDmrYmUNkiuPELWy8avAx/ukbvz4qq3ipEfzJb/AM8j+BYvl/pRRT5UeVWzOutiNfHQtyTFC\
    Vz/AHDt/wAazrvxZ9ocsLOMMerFiSfrRRVKKPMq5niHpzFGbxDeSABRFGByNsa1AdYvySftMn50UVaij\
    jeJqy1cmf/Z
    """

    private static let bellData: Data? = Data(base64Encoded: bellBase64, options: .ignoreUnknownCharacters)
    private static let ropeData: Data? = Data(base64Encoded: ropeBraidBase64, options: .ignoreUnknownCharacters)
    private static let tileData: Data? = Data(base64Encoded: wovenTileBase64, options: .ignoreUnknownCharacters)

    public static let bellUIImage: UIImage? = {
        if let img = UIImage(named: "Bell") { return img }
        guard let data = bellData else { return nil }
        return UIImage(data: data)
    }()

    public static let ropeBraidCGImage: CGImage? = {
        if let cg = UIImage(named: "RopeBraid")?.cgImage { return cg }
        guard let data = ropeData, let img = UIImage(data: data) else { return nil }
        return img.cgImage
    }()

    public static let wovenTileUIImage: UIImage? = {
        if let img = UIImage(named: "WovenTile") { return img }
        guard let data = tileData else { return nil }
        return UIImage(data: data)
    }()
}

/// Stand-in for `Image("Bell")` ensuring the bell renders cleanly.
public struct BellImage: View {
    public init() {}
    public var body: some View {
        if let uiImage = AppAssets.bellUIImage {
            Image(uiImage: uiImage)
                .resizable()
        } else {
            Image("Bell")
                .resizable()
        }
    }
}
