import TriageCore

extension Workspace {
    func title(_ action: Action) -> String {
        switch action {
        case .fix: t("Fix VoiceOver onboarding", "إصلاح بدء الاستخدام مع VoiceOver")
        case .investigate: t("Reproduce the blocker", "إعادة إنتاج المشكلة")
        case .requestEvidence: t("Request evidence", "طلب دليل")
        case .theme: t("Build dark mode", "إضافة الوضع الداكن")
        case .deferWork: t("Defer this work", "تأجيل العمل")
        case .existing: t("Already on the board", "المهمة مسجلة بالفعل")
        }
    }
    func explanation(_ action: Action) -> String {
        switch action {
        case .fix:
            t("VoiceOver skips Continue. Restore access before adding dark mode.",
              "يتخطى قارئ الشاشة زر «متابعة». استعد إمكانية الوصول قبل إضافة الوضع الداكن.")
        case .investigate:
            t("The full fix takes three days. Reproduce the issue and write a failing test first.",
              "يحتاج الإصلاح إلى ثلاثة أيام. أعد إنتاج المشكلة واكتب اختبارًا يكشفها أولًا.")
        case .requestEvidence:
            t("The test report is missing. Ask QA for a reproduction before planning a fix.",
              "تقرير الاختبار غير متوفر. اطلب من فريق الجودة إعادة إنتاج المشكلة قبل اقتراح الإصلاح.")
        case .theme:
            t("No onboarding blocker is in the current group. The theme fits the available time.",
              "لا توجد مشكلة تمنع بدء الاستخدام في المجموعة الحالية. الوقت كافٍ لإضافة الوضع الداكن.")
        case .deferWork:
            t("No supported task fits this sprint. Check the groups and estimates.",
              "لا توجد مهمة مناسبة لهذه الفترة. راجع المجموعات والتقديرات.")
        case .existing:
            t("Review the saved ticket or undo it before choosing another task.",
              "راجع المهمة المحفوظة أو تراجع عنها قبل اختيار مهمة أخرى.")
        }
    }
    func acceptance(_ action: Action) -> String {
        switch action {
        case .fix:
            t("QA can focus and activate Continue with VoiceOver, then finish setup in English and Arabic.",
              "يستطيع فريق الجودة تحديد زر «متابعة» وتفعيله عبر VoiceOver وإكمال الإعداد بالإنجليزية والعربية.")
        case .investigate:
            t("The iOS owner records repeatable steps, expected focus order and a failing test for both languages.",
              "يوثق مطور iOS خطوات إعادة الإنتاج وترتيب التركيز المتوقع واختبارًا يكشف المشكلة في اللغتين.")
        case .theme:
            t("Verify both appearances in the editor at large text sizes. The choice survives a relaunch.",
              "تحقق من مظهري المحرر مع النص الكبير وحفظ الاختيار بعد إعادة التشغيل.")
        default: explanation(action)
        }
    }
    func topic(_ group: Topic) -> String {
        switch group {
        case .accessibility: "VoiceOver"
        case .theme: t("Dark mode", "الوضع الداكن")
        case .other: t("Other", "أخرى")
        }
    }
    func step(_ key: String) -> String {
        switch key {
        case "groupReports": t("Group related reports", "تجميع البلاغات المتشابهة")
        case "readEvidence": t("Check evidence Q01", "فحص الدليل Q01")
        case "readCapacity": t("Compare effort with capacity", "مقارنة الجهد بالوقت المتاح")
        case "readBoard": t("Look for an existing ticket", "البحث عن مهمة موجودة")
        default: t("Propose a decision", "اقتراح قرار")
        }
    }
    func duration(_ count: Int) -> String { count == 1 ? t("1 day", "يوم واحد") : t("3 days", "٣ أيام") }
}
