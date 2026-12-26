import AppKit
import SwiftUI

struct CommunityGroupSheetView: View {
    static let groupName = "Val-Wine"
    static let groupNumber = "752982713"
    static let groupInviteURL = URL(string: "https://qm.qq.com/q/s2JfkmNh7M")!

    @ObservedObject var manager: WineContainerManager
    @State private var copied = false

    private var qrImage: NSImage? {
        guard let url = Bundle.main.url(forResource: "qq-group-qr", withExtension: "png") else {
            return nil
        }
        return NSImage(contentsOf: url)
    }

    var body: some View {
        VStack(alignment: .center, spacing: 0) {
            headerView
                .padding(.bottom, 16)
            groupNumberCard
                .padding(.bottom, 12)
            inviteLinkButton
                .padding(.bottom, 16)
            qrCodeCard
        }
        .padding(24)
        .frame(width: 380)
        .background(Color(hex: 0x0D141F))
        .overlay(
            Rectangle()
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(Color.valRed)
                .frame(width: 3)
        }
    }

    private var headerView: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text("VAL-WINE · COMMUNITY")
                    .font(.system(size: 10.5, weight: .bold))
                    .tracking(1.8)
                    .foregroundStyle(Color.valRed)

                Text("进入交流群【\(Self.groupName)】")
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(.white)
            }

            Spacer()

            Button(action: { manager.showCommunitySheet = false }) {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white.opacity(0.68))
                    .frame(width: 26, height: 26)
                    .background(Color.white.opacity(0.08))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
    }

    private var groupNumberCard: some View {
        let fg: Color = copied ? Color(hex: 0x34D399) : .white.opacity(0.86)
        let bg: Color = copied ? Color(hex: 0x34D399).opacity(0.16) : Color.white.opacity(0.08)
        let border: Color = copied ? Color(hex: 0x34D399).opacity(0.5) : Color.white.opacity(0.14)

        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("QQ 交流群号")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.white.opacity(0.55))
                Text(Self.groupNumber)
                    .font(.system(size: 22, weight: .heavy, design: .monospaced))
                    .tracking(1.2)
                    .foregroundStyle(.white)
                    .textSelection(.enabled)
            }

            Spacer()

            Button(action: copyGroupNumber) {
                HStack(spacing: 5) {
                    Image(systemName: copied ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 11, weight: .semibold))
                    Text(copied ? "已复制" : "复制群号")
                        .font(.system(size: 11.5, weight: .semibold))
                }
                .foregroundStyle(fg)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(bg)
                .overlay(
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(border, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 5))
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                if hovering { NSCursor.pointingHand.set() } else { NSCursor.arrow.set() }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(Color.white.opacity(0.05))
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color.white.opacity(0.10), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }

    private var inviteLinkButton: some View {
        Button(action: {
            NSWorkspace.shared.open(Self.groupInviteURL)
        }) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.up.right.square.fill")
                    .font(.system(size: 13.5, weight: .bold))
                Text("一键打开加群链接")
                    .font(.system(size: 13.5, weight: .bold))
                    .tracking(0.8)
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(Color.valRed)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .shadow(color: Color.valRed.opacity(0.28), radius: 10, x: 0, y: 4)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            if hovering { NSCursor.pointingHand.set() } else { NSCursor.arrow.set() }
        }
    }

    private var qrCodeCard: some View {
        VStack(spacing: 8) {
            if let img = qrImage {
                Image(nsImage: img)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(1, contentMode: .fit)
                    .frame(width: 216, height: 216)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.14), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.35), radius: 12, x: 0, y: 6)
            } else {
                Text("未找到二维码图片资源")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.55))
                    .frame(width: 216, height: 216)
            }

            Text("使用手机 QQ 扫一扫加入交流群")
                .font(.system(size: 11.5))
                .foregroundStyle(.white.opacity(0.60))
        }
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.28))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func copyGroupNumber() {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(Self.groupNumber, forType: .string)
        copied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            copied = false
        }
    }
}
