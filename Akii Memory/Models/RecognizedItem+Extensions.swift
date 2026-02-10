import SwiftUI

// 扩展 ItemType，为它添加 UI 相关的属性
// 这样你就可以直接用 item.type.iconName 了
extension ItemType {
    
    var iconName: String {
        switch self {
        case .pickup:
            return "shippingbox.fill"
        case .other:
            return "doc.text.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .pickup:
            return .blue
        case .other:
            return .gray
        }
    }
    
    var title: String {
        switch self {
        case .pickup:
            return "取件/取餐"
        case .other:
            return "其他文本"
        }
    }
}