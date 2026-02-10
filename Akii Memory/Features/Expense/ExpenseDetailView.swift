import SwiftUI
import SwiftData

struct ExpenseDetailView: View {
    @Bindable var expense: Expense
    @Environment(\.dismiss) var dismiss

    // ✅ 定义分类选项列表
    private let categories = ["餐饮", "交通", "购物", "娱乐", "居住", "医疗", "教育", "工作", "理财", "其他"]

    var body: some View {
        ScrollView {
            VStack(spacing: 30) {
                // MARK: - 1. 顶部核心信息
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color(.quaternarySystemFill))
                            .frame(width: 72, height: 72)
                        
                        Image(systemName: getIconName(for: expense.category))
                            .font(.system(size: 30))
                            .foregroundStyle(.primary)
                    }
                    .padding(.bottom, 8)
                    
                    Text(formatCurrency(expense.amount))
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                    
                    Text(expense.merchant ?? (expense.note.isEmpty ? "未填写商户" : expense.note))
                        .font(.body)
                        .foregroundStyle(.secondary)
                    
                    HStack(spacing: 4) {
                        Image(systemName: "tag.fill")
                            .font(.caption)
                        Text(expense.category)
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color(.tertiarySystemFill))
                    .clipShape(Capsule())
                    .padding(.top, 4)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 20)
                
                // MARK: - 2. 交易详情卡片
                VStack(spacing: 0) {
                    sectionHeader("交易详情")
                    
                    Group {
                        DetailRow(label: "交易对象", value: expense.merchant ?? "未知")
                        CustomDivider()
                        
                        DetailRow(label: "交易时间", value: formatDate(expense.date))
                        CustomDivider()
                        
                        // ✅ 修改：交易类型 (支出/收入) - 使用 Menu 切换
                        Menu {
                            Picker("选择类型", selection: $expense.type) {
                                ForEach(ExpenseType.allCases) { type in
                                    Text(type.rawValue).tag(type)
                                }
                            }
                        } label: {
                            HStack {
                                Text("交易类型").foregroundStyle(.secondary)
                                Spacer()
                                Text(expense.type.rawValue).foregroundStyle(.primary)
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.caption2).foregroundStyle(.tertiary)
                            }
                            .padding()
                        }
                        CustomDivider()

                        // ✅ 修改：交易分类 (购物/餐饮等) - 使用 Menu 切换
                        Menu {
                            Picker("选择分类", selection: $expense.category) {
                                ForEach(categories, id: \.self) { category in
                                    Text(category).tag(category)
                                }
                            }
                        } label: {
                            HStack {
                                Text("交易分类").foregroundStyle(.secondary)
                                Spacer()
                                Text(expense.category).foregroundStyle(.primary)
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.caption2).foregroundStyle(.tertiary)
                            }
                            .padding()
                        }
                        CustomDivider()
                        
                        DetailRow(
                            label: "支付方式",
                            value: expense.paymentSource ?? "电子支付",
                            icon: getPaymentIcon(for: expense.paymentSource)
                        )
                        CustomDivider()
                        
                        NavigationLink {
                            EditNoteView(note: $expense.note)
                        } label: {
                            HStack {
                                Text("备注").foregroundStyle(.secondary)
                                Spacer()
                                Text(expense.note.isEmpty ? "添加" : expense.note)
                                    .foregroundStyle(Color.accentColor)
                                Image(systemName: "chevron.right")
                                    .font(.caption).foregroundStyle(.tertiary)
                            }
                            .padding()
                        }
                    }
                }
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                
                // MARK: - 3. 资金信息卡片
                VStack(spacing: 0) {
                    sectionHeader("资金结算")
                    Group {
                        DetailRow(label: "应付金额", value: formatCurrency(expense.amount))
                        CustomDivider()
                        DetailRow(label: "手续费", value: "¥0.00")
                    }
                }
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))
                
                if let data = expense.imageData, let uiImage = UIImage(data: data) {
                    VStack(alignment: .leading, spacing: 12) {
                        sectionHeader("原始凭证")
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .cornerRadius(12)
                    }
                }
                
                Spacer().frame(height: 40)
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
    }
    
    // MARK: - Helper Methods
    
    private func sectionHeader(_ title: String) -> some View {
        HStack {
            Text(title).font(.headline).fontWeight(.bold).foregroundStyle(.secondary)
            Spacer()
        }
        .padding(16)
    }
    
    private func formatCurrency(_ amount: Double) -> String {
        return "¥" + String(format: "%.2f", amount)
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy年MM月dd日 HH:mm"
        return formatter.string(from: date)
    }
    
    private func getIconName(for category: String) -> String {
        if category.contains("餐饮") { return "fork.knife" }
        if category.contains("交通") { return "car.fill" }
        if category.contains("购物") { return "bag.fill" }
        if category.contains("工资") { return "banknote.fill" }
        return "cart.fill"
    }

    private func getPaymentIcon(for source: String?) -> String {
        guard let source = source?.lowercased() else { return "creditcard.fill" }
        if source.contains("微信") { return "message.fill" }
        if source.contains("支付宝") || source.contains("余额宝") { return "checkmark.shield.fill" }
        if source.contains("银行") || source.contains("卡") { return "creditcard.fill" }
        if source.contains("现金") { return "banknote.fill" }
        return "creditcard.fill"
    }
}

// MARK: - 辅助组件
struct DetailRow: View {
    let label: String
    let value: String
    var icon: String? = nil
    
    var body: some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            if let icon = icon {
                Image(systemName: icon).foregroundStyle(.green)
            }
            Text(value).foregroundStyle(.primary)
        }
        .padding()
        .contentShape(Rectangle())
    }
}

struct CustomDivider: View {
    var body: some View {
        Divider()
            .padding(.leading, 16)
            .background(Color(.separator))
    }
}

struct EditNoteView: View {
    @Binding var note: String
    var body: some View {
        Form {
            Section {
                TextField("输入备注", text: $note)
            } footer: {
                Text("备注将同步显示在账单详情中")
            }
        }
        .navigationTitle("编辑备注")
        .background(Color(.systemGroupedBackground))
    }
}
