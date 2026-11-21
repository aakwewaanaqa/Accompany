//
//  Persona.swift
//  Accompany
//

// 手上拿的是哪把工具，像 Illustrator 的黑箭頭（V）和白箭頭（A）。
// 物件的選取不屬於任何 persona：兩邊共用 Editor.shared.selection，切過去不用重選。
//   object  點物件選物件，G / R 動物件
//   path    Viewport 只選點（點選、框選）；顯示 selection 裡每個物件的 handle，G / R 動選到的點
// 選到的點也不放在這裡，切回 object 再切回來還在。
enum Persona {
    case object
    case path
}

// 全域的點：哪個物件 + 物件裡的哪一個點（形狀在 sceneGUI 給的 key）。跨物件多選、snap 都靠它。
struct PointRef: Hashable {
    var node: Node.ID
    var key : AnyHashable
}


