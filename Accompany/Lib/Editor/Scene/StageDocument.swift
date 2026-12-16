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

/// 文件 data ↔ Repo 的轉換邏輯（不碰 View，可以直接 unit test）
@MainActor
struct DocumentSync {
    let repo : Repo

    /// 開檔：空 data = 新文件。解碼失敗就丟錯，Repo 保持原狀
    func load(_ data: Data) throws {
        repo.load(data.isEmpty ? Stage() : try JSONDecoder().decode(Stage.self, from: data))
    }

    /// 存檔：目前 Repo 裡的 Stage → data
    func save() throws -> Data {
        try Stage.encoder().encode(repo.getStage())
    }
}

/// 一份文件視窗的根：持有自己的 Workspace，開檔時載入它的 Repo，之後每次 mutate（revision 變）寫回文件。
/// 往下傳 Workspace：View 用 environment、選單用 focusedSceneValue；視窗取得 focus 時切 Workspace.focused
@MainActor
struct DocumentBridge : View {
    @Binding var document : StageDocument
    @State private var loadError : String?
    @State private var workspace = Workspace()
    @Environment(\.appearsActive) private var appearsActive

    private var sync : DocumentSync { DocumentSync(repo: workspace.repo) }

    var body: some View {
        if let loadError {
            Text("開檔失敗：\(loadError)").padding()
        } else {
            Stage.ViewSection()
                .environment(workspace)
                .focusedSceneValue(\.workspace, workspace)
                .onAppear { load() }
                .onChange(of: workspace.repo.revision) { save() }
                .onChange(of: appearsActive, initial: true) { _, active in
                    if active { Workspace.focused = workspace }
                }
                .onDisappear {
                    // 關掉的是 focus 中的文件 → 面板先換成空白的，等下一個視窗取得 focus
                    if Workspace.focused === workspace { Workspace.focused = Workspace() }
                }
        }
    }

    private func load() {
        do    { try sync.load(document.data) }
        catch { loadError = "\(error)" }
    }

    private func save() {
        do    { document.data = try sync.save() }
        catch { print("❌ 存檔編碼失敗：\(error)") }
    }
}
