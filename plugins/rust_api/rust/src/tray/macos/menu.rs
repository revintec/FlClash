use super::super::emit;
use crate::api::tray::{TrayItem, TrayItemKind, TraySignalKind};
use objc2::rc::Retained;
use objc2::{
    available, define_class, msg_send, sel, AllocAnyThread, DefinedClass, MainThreadMarker,
    MainThreadOnly,
};
use objc2_app_kit::{
    NSControlStateValueOff, NSControlStateValueOn, NSMenu, NSMenuItem, NSMenuItemBadge,
};
use objc2_foundation::{NSObject, NSString};

define_class!(
    #[unsafe(super(NSMenu, NSObject))]
    #[thread_kind = MainThreadOnly]
    #[name = "FlClashTrayMenu"]
    pub(in super::super) struct TrayMenu;

    impl TrayMenu {
        #[unsafe(method(selectItem:))]
        fn select_item(&self, sender: &NSMenuItem) {
            emit(TraySignalKind::ItemSelected, sender.tag() as u32);
        }
    }
);

impl TrayMenu {
    pub fn new(mtm: MainThreadMarker, items: &[TrayItem]) -> Retained<Self> {
        let this = Self::alloc(mtm).set_ivars(());
        let menu: Retained<Self> =
            unsafe { msg_send![super(this), initWithTitle: &*NSString::from_str("")] };
        menu.setAutoenablesItems(false);
        for entry in items {
            menu.addItem(&menu.make_item(mtm, entry));
        }
        menu
    }

    fn make_item(&self, mtm: MainThreadMarker, entry: &TrayItem) -> Retained<NSMenuItem> {
        if entry.kind == TrayItemKind::Separator {
            return NSMenuItem::separatorItem(mtm);
        }
        let item = NSMenuItem::new(mtm);
        item.setTitle(&NSString::from_str(&entry.label));
        if let Some(detail) = entry.detail.as_ref().filter(|s| !s.is_empty()) {
            if available!(macos = 14) {
                let badge = NSMenuItemBadge::initWithString(
                    NSMenuItemBadge::alloc(),
                    &NSString::from_str(detail),
                );
                item.setBadge(Some(&badge));
            } else {
                item.setTitle(&NSString::from_str(&format!("{}  {}", entry.label, detail)));
            }
        }
        item.setTag(entry.id as isize);
        item.setEnabled(entry.enabled);
        let checked = entry.kind == TrayItemKind::Checkbox && entry.checked;
        item.setState(if checked {
            NSControlStateValueOn
        } else {
            NSControlStateValueOff
        });
        if entry.kind == TrayItemKind::Submenu {
            item.setSubmenu(Some(&TrayMenu::new(mtm, &entry.items)));
        } else {
            unsafe {
                item.setTarget(Some(self));
                item.setAction(Some(sel!(selectItem:)));
            }
        }
        item
    }
}
