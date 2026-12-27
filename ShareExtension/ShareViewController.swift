import UIKit
import UniformTypeIdentifiers

@MainActor
final class ShareViewController: UIViewController {
    private let message = UILabel()
    private let save = UIButton(type: .system)
    private let preview = UITextView()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        let title = UILabel()
        title.text = "SprintTriage"
        title.font = .preferredFont(forTextStyle: .title2)
        message.font = .preferredFont(forTextStyle: .callout)
        message.numberOfLines = 0
        message.text = "Use fictional text about the sample app only. Shared reports are saved locally."
        for label in [title, message] { label.adjustsFontForContentSizeCategory = true }
        preview.font = .preferredFont(forTextStyle: .body)
        preview.adjustsFontForContentSizeCategory = true
        preview.isEditable = false
        preview.backgroundColor = .secondarySystemBackground
        preview.layer.cornerRadius = 14
        preview.textContainerInset = .init(top: 16, left: 12, bottom: 16, right: 12)
        save.configuration = .filled()
        save.setTitle("Add to feedback", for: .normal)
        save.isEnabled = false
        save.addTarget(self, action: #selector(addReport), for: .touchUpInside)
        let cancel = UIButton(type: .system)
        cancel.setTitle("Cancel", for: .normal)
        cancel.addTarget(self, action: #selector(stop), for: .touchUpInside)
        let stack = UIStackView(arrangedSubviews: [title, message, preview, save, cancel])
        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        let g = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: g.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: g.trailingAnchor, constant: -20),
            stack.topAnchor.constraint(equalTo: g.topAnchor, constant: 20),
            stack.bottomAnchor.constraint(equalTo: g.bottomAnchor, constant: -16),
            save.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
        ])
        let type = UTType.plainText.identifier
        let items = extensionContext?.inputItems.compactMap { $0 as? NSExtensionItem } ?? []
        guard let provider = items.flatMap({ $0.attachments ?? [] }).first(where: { $0.hasItemConformingToTypeIdentifier(type) })
        else { message.text = "Select a plain text report to share."; return }
        provider.loadItem(forTypeIdentifier: type, options: nil) { [weak self] value, _ in
            let text = (value as? String) ?? (value as? Data).flatMap { String(data: $0, encoding: .utf8) }
            Task { @MainActor in
                guard let self else { return }
                guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                      text.count <= InboxBridge.maxLength, text.utf8.count <= 2048 else {
                    self.message.text = "Select up to 240 characters of plain text."
                    return
                }
                self.preview.text = text
                self.save.isEnabled = true
            }
        }
    }

    @objc private func addReport() {
        do {
            try InboxBridge.save(preview.text)
            extensionContext?.completeRequest(returningItems: nil)
        } catch InboxBridge.Issue.full {
            message.text = "Remove an imported report from the app before adding another."
        } catch {
            message.text = "Couldn’t save the report. Check the App Group configuration."
        }
    }

    @objc private func stop() {
        extensionContext?.cancelRequest(withError: CocoaError(.userCancelled))
    }
}
