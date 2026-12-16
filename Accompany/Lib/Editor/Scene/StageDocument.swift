//
//  StageDocument.swift
//  Accompany
//

import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    /// 副檔名 .accompany，內容是 JSON（宣告在 Info.plist）
    static let accompanyStage = UTType(exportedAs: "com.ponito.accompany.stage")
}

/// DocumentGroup 用的檔案：只存 Data，不存 Stage。
/// FileDocument 可能在背景執行緒被呼叫，Stage 是 @MainActor，所以編解碼留在 main actor（DocumentBridge）做。
struct StageDocument : FileDocument {
    static let readableContentTypes : [UTType] = [.accompanyStage]

    var data : Data = Data()      // 空 = 新文件

    init() {}

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

/// 文件 ↔ Repo.s 的橋：開檔時載入 Repo，之後每次 mutate 把 Stage 寫回文件。
/// 現在 Repo 是全域唯一 → 一次只該開一份文件（見回覆裡的架構債）
@MainActor
struct DocumentBridge : View {
    @Binding var document : StageDocument
    @State private var loadError : String?

    var body: some View {
        if let loadError {
            Text("開檔失敗：\(loadError)").padding()
        } else {
            Stage.ViewSection()
                .onAppear { load() }
                .onChange(of: Repo.s.revision) { save() }
        }
    }

    private func load() {
        guard !document.data.isEmpty else { Repo.s.load(Stage()); return }
        do    { Repo.s.load(try JSONDecoder().decode(Stage.self, from: document.data)) }
        catch { loadError = "\(error)" }
    }

    private func save() {
        do    { document.data = try Stage.encoder().encode(Repo.s.getStage()) }
        catch { print("❌ 存檔編碼失敗：\(error)") }
    }
}
