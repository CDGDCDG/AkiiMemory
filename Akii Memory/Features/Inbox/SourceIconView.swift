//
//  SourceIconView.swift
//  Akii Memory
//
//  Created by DoGGle Chen on 2/12/26.
//


import SwiftUI

struct SourceIconView: View {
    let text: String
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: getIconInfo().icon) // 使用 systemName 兼容性更好
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 14, height: 14)
                .foregroundStyle(getIconInfo().color)
            
            Text(getIconInfo().name)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
    
    // 根据文本内容推断来源图标、名称和颜色
    func getIconInfo() -> (icon: String, name: String, color: Color) {
        let textLower = text.lowercased()
        
        if textLower.contains("微信") || textLower.contains("wechat") {
            return ("message.fill", "微信", .green)
        }
        if textLower.contains("淘宝") || textLower.contains("天猫") || textLower.contains("taobao") {
            return ("cart.fill", "淘宝", .orange)
        }
        if textLower.contains("支付宝") || textLower.contains("alipay") {
            return ("creditcard.fill", "支付宝", .blue)
        }
        if textLower.contains("菜鸟") || textLower.contains("快递") || textLower.contains("取件") {
            return ("shippingbox.fill", "物流", .blue)
        }
        if textLower.contains("京东") || textLower.contains("jd") {
            return ("bag.fill", "京东", .red)
        }
        
        // 默认兜底图标
        return ("text.bubble.fill", "记录", .gray)
    }
}

#Preview {
    VStack(spacing: 10) {
        SourceIconView(text: "微信支付凭证")
        SourceIconView(text: "淘宝订单信息")
        SourceIconView(text: "菜鸟驿站取件码")
    }
}