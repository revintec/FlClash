use super::super::emit;
use crate::api::tray::{TrayIconPlacement, TrayImage, TraySignalKind};
use objc2::rc::Retained;
use objc2::runtime::AnyObject;
use objc2::{
    define_class, msg_send, sel, AllocAnyThread, DefinedClass, MainThreadMarker, MainThreadOnly,
};
use objc2_app_kit::{
    NSApplication, NSAttributedStringNSExtendedStringDrawing, NSAttributedStringNSStringDrawing,
    NSBezierPath, NSBitmapImageRep, NSColor, NSControl, NSEventMask, NSEventModifierFlags,
    NSEventType, NSFont, NSFontAttributeName, NSFontWeightRegular, NSForegroundColorAttributeName,
    NSImage, NSImageAlignment, NSImageScaling, NSImageView, NSLayoutConstraint,
    NSLayoutConstraintOrientation, NSLayoutPriorityRequired, NSResponder, NSStackView,
    NSStackViewDistribution, NSStatusBar, NSStatusBarButton, NSStatusItem, NSStringDrawingOptions,
    NSUserInterfaceLayoutOrientation, NSVariableStatusItemLength, NSView, NSViewNoIntrinsicMetric,
};
use objc2_foundation::{
    NSArray, NSAttributedString, NSAttributedStringKey, NSData, NSDictionary, NSObject, NSPoint,
    NSRect, NSSize, NSString,
};
use std::cell::{Cell, RefCell};

const TITLE_MIN_WIDTH: f64 = 42.0;
const TITLE_FONT_SIZE: f64 = 9.0;
const TITLE_LINE_HEIGHT: f64 = 13.0;

pub(super) fn image(spec: &TrayImage) -> Option<Retained<NSImage>> {
    let size = NSSize::new(f64::from(spec.size), f64::from(spec.size));
    let image = NSImage::initWithSize(NSImage::alloc(), size);
    for png in &spec.pngs {
        let Some(rep) = NSBitmapImageRep::imageRepWithData(&NSData::with_bytes(png)) else {
            continue;
        };
        rep.setSize(size);
        image.addRepresentation(&rep);
    }
    if image.representations().count() == 0 {
        return None;
    }
    image.setTemplate(spec.template);
    Some(image)
}

pub(super) struct StatusItem {
    item: Retained<NSStatusItem>,
    content: Retained<ContentView>,
}

impl StatusItem {
    pub fn new(mtm: MainThreadMarker) -> Result<Self, String> {
        let bar = NSStatusBar::systemStatusBar();
        let item = bar.statusItemWithLength(NSVariableStatusItemLength);
        let Some(button) = item.button(mtm) else {
            bar.removeStatusItem(&item);
            return Err("the status item came without a button".into());
        };
        let content = ContentView::new(mtm);
        unsafe {
            button.setTarget(Some(&content));
            button.setAction(Some(sel!(activateStatusItem:)));
        }
        button.sendActionOn(NSEventMask::LeftMouseUp | NSEventMask::RightMouseUp);
        button.addSubview(&content);
        content.setTranslatesAutoresizingMaskIntoConstraints(false);
        activate(&[
            content
                .leadingAnchor()
                .constraintEqualToAnchor(&button.leadingAnchor()),
            content
                .trailingAnchor()
                .constraintEqualToAnchor(&button.trailingAnchor()),
            content
                .topAnchor()
                .constraintEqualToAnchor(&button.topAnchor()),
            content
                .bottomAnchor()
                .constraintEqualToAnchor(&button.bottomAnchor()),
            content
                .heightAnchor()
                .constraintEqualToConstant(bar.thickness()),
        ]);
        Ok(Self { item, content })
    }

    pub fn item(&self) -> &Retained<NSStatusItem> {
        &self.item
    }

    pub fn set_image(&self, image: &NSImage, placement: TrayIconPlacement, badge: u32) {
        if self.content.set_image(image, placement, badge) {
            self.refit();
        }
    }

    pub fn set_title(&self, title: &str) {
        if self.content.ivars().title.set_title(title) {
            self.refit();
        }
    }

    pub fn remove(self) {
        NSStatusBar::systemStatusBar().removeStatusItem(&self.item);
    }

    fn refit(&self) {
        if let Some(button) = self.button() {
            button.sizeToFit();
        }
    }

    fn button(&self) -> Option<Retained<NSStatusBarButton>> {
        self.item.button(self.content.mtm())
    }
}

fn activate(constraints: &[Retained<NSLayoutConstraint>]) {
    NSLayoutConstraint::activateConstraints(&NSArray::from_retained_slice(constraints));
}

pub(super) struct ContentIvars {
    image: Retained<BadgedIcon>,
    title: Retained<TitleView>,
    stack: Retained<NSStackView>,
}

define_class!(
    #[unsafe(super(NSView, NSResponder, NSObject))]
    #[thread_kind = MainThreadOnly]
    #[name = "FlClashTrayContentView"]
    #[ivars = ContentIvars]
    pub(super) struct ContentView;

    impl ContentView {
        #[unsafe(method(hitTest:))]
        fn hit_test(&self, _point: NSPoint) -> *mut NSView {
            std::ptr::null_mut()
        }

        #[unsafe(method(activateStatusItem:))]
        fn activate_item(&self, _sender: &NSStatusBarButton) {
            let secondary = NSApplication::sharedApplication(self.mtm()).currentEvent().is_some_and(|event| {
                event.r#type() == NSEventType::RightMouseUp || event.modifierFlags().contains(NSEventModifierFlags::Control)
            });
            emit(if secondary { TraySignalKind::MenuRequested } else { TraySignalKind::IconActivated }, 0);
        }
    }
);

impl ContentView {
    fn new(mtm: MainThreadMarker) -> Retained<Self> {
        let image = BadgedIcon::new(mtm);
        image.setImageAlignment(NSImageAlignment::AlignLeft);
        image.setImageScaling(NSImageScaling::ScaleProportionallyDown);
        image.setHidden(true);
        image.setContentHuggingPriority_forOrientation(
            NSLayoutPriorityRequired,
            NSLayoutConstraintOrientation::Horizontal,
        );
        let title = TitleView::new(mtm);
        title.setHidden(true);
        let stack = NSStackView::new(mtm);
        stack.setOrientation(NSUserInterfaceLayoutOrientation::Horizontal);
        stack.setSpacing(6.0);
        stack.setDistribution(NSStackViewDistribution::EqualSpacing);

        let this = Self::alloc(mtm).set_ivars(ContentIvars {
            image,
            title,
            stack,
        });
        let view: Retained<Self> = unsafe { msg_send![super(this), initWithFrame: NSRect::ZERO] };
        let ivars = view.ivars();
        view.addSubview(&ivars.stack);
        ivars
            .stack
            .setTranslatesAutoresizingMaskIntoConstraints(false);
        activate(&[
            ivars
                .stack
                .leadingAnchor()
                .constraintEqualToAnchor_constant(&view.leadingAnchor(), 8.0),
            ivars
                .stack
                .trailingAnchor()
                .constraintEqualToAnchor_constant(&view.trailingAnchor(), -8.0),
            ivars
                .stack
                .topAnchor()
                .constraintEqualToAnchor(&view.topAnchor()),
            ivars
                .stack
                .bottomAnchor()
                .constraintEqualToAnchor(&view.bottomAnchor()),
        ]);
        view.apply_placement(TrayIconPlacement::Leading);
        ivars
            .title
            .setTranslatesAutoresizingMaskIntoConstraints(false);
        ivars.title.setContentHuggingPriority_forOrientation(
            NSLayoutPriorityRequired,
            NSLayoutConstraintOrientation::Horizontal,
        );
        ivars
            .title
            .setContentCompressionResistancePriority_forOrientation(
                NSLayoutPriorityRequired,
                NSLayoutConstraintOrientation::Horizontal,
            );
        activate(&[ivars
            .title
            .widthAnchor()
            .constraintGreaterThanOrEqualToConstant(TITLE_MIN_WIDTH)]);
        view
    }

    fn set_image(&self, image: &NSImage, placement: TrayIconPlacement, badge: u32) -> bool {
        let view = &self.ivars().image;
        let was_hidden = view.isHidden();
        let previous = view.intrinsicContentSize();
        view.setImage(Some(image));
        view.set_badge(badge);
        view.setHidden(false);
        self.apply_placement(placement);
        was_hidden || previous != view.intrinsicContentSize()
    }

    fn apply_placement(&self, placement: TrayIconPlacement) {
        let ivars = self.ivars();
        let image: &NSView = &ivars.image;
        let title: &NSView = &ivars.title;
        let wanted = match placement {
            TrayIconPlacement::Leading => [image, title],
            TrayIconPlacement::Trailing => [title, image],
        };
        let current = ivars.stack.arrangedSubviews().to_vec();
        let in_place = current.len() == wanted.len()
            && current
                .iter()
                .zip(wanted)
                .all(|(view, wanted)| std::ptr::eq(&**view, wanted));
        if in_place {
            return;
        }
        for view in &current {
            ivars.stack.removeArrangedSubview(view);
        }
        for (index, view) in wanted.into_iter().enumerate() {
            ivars
                .stack
                .insertArrangedSubview_atIndex(view, index as isize);
        }
    }
}

const BADGE_HEIGHT: f64 = 13.0;
const BADGE_OVERLAP: f64 = 4.0;

struct BadgeIvars {
    label: RefCell<Option<Retained<NSAttributedString>>>,
    count: Cell<u32>,
    width: Cell<f64>,
}

define_class!(
    #[unsafe(super(NSImageView, NSControl, NSView, NSResponder, NSObject))]
    #[thread_kind = MainThreadOnly]
    #[name = "FlClashBadgedTrayIcon"]
    #[ivars = BadgeIvars]
    struct BadgedIcon;

    impl BadgedIcon {
        #[unsafe(method(intrinsicContentSize))]
        fn intrinsic_size(&self) -> NSSize {
            let mut size = self.image().map_or(NSSize::ZERO, |image| image.size());
            size.width += (self.ivars().width.get() - BADGE_OVERLAP).max(0.0);
            size
        }

        #[unsafe(method(drawRect:))]
        fn draw_rect(&self, dirty: NSRect) {
            let _: () = unsafe { msg_send![super(self), drawRect: dirty] };
            let label = self.ivars().label.borrow();
            let Some(label) = &*label else { return };
            let bounds = self.bounds();
            let width = self.ivars().width.get();
            let x = bounds.size.width - width;
            let y = if self.isFlipped() { 0.0 } else { bounds.size.height - BADGE_HEIGHT };
            let rect = NSRect::new(NSPoint::new(x, y), NSSize::new(width, BADGE_HEIGHT));
            NSColor::systemRedColor().setFill();
            NSBezierPath::bezierPathWithRoundedRect_xRadius_yRadius(rect, BADGE_HEIGHT / 2.0, BADGE_HEIGHT / 2.0).fill();
            let size = label.size();
            label.drawAtPoint(NSPoint::new(x + (width - size.width) / 2.0, y + (BADGE_HEIGHT - size.height) / 2.0));
        }
    }
);

impl BadgedIcon {
    fn new(mtm: MainThreadMarker) -> Retained<Self> {
        let this = Self::alloc(mtm).set_ivars(BadgeIvars {
            label: RefCell::new(None),
            count: Cell::new(0),
            width: Cell::new(0.0),
        });
        unsafe { msg_send![super(this), initWithFrame: NSRect::ZERO] }
    }

    fn set_badge(&self, count: u32) {
        let count = count.min(100);
        if self.ivars().count.replace(count) == count {
            return;
        }
        let label = (count > 0).then(|| {
            let text = if count > 99 {
                "99+".to_owned()
            } else {
                count.to_string()
            };
            let font = NSFont::boldSystemFontOfSize(9.0);
            let color = NSColor::whiteColor();
            let keys = unsafe { [NSFontAttributeName, NSForegroundColorAttributeName] };
            let values: [&AnyObject; 2] = [&font, &color];
            let attrs = NSDictionary::from_slices(&keys, &values);
            unsafe {
                NSAttributedString::initWithString_attributes(
                    NSAttributedString::alloc(),
                    &NSString::from_str(&text),
                    Some(&attrs),
                )
            }
        });
        self.ivars().width.set(
            label
                .as_ref()
                .map_or(0.0, |s| BADGE_HEIGHT.max(s.size().width.ceil() + 5.0)),
        );
        self.ivars().label.replace(label);
        self.invalidateIntrinsicContentSize();
        NSView::setNeedsDisplay(self, true);
    }
}

pub(super) struct TitleIvars {
    lines: RefCell<Vec<Retained<NSAttributedString>>>,
    width: Cell<f64>,
}

define_class!(
    #[unsafe(super(NSView, NSResponder, NSObject))]
    #[thread_kind = MainThreadOnly]
    #[name = "FlClashTrayTitleView"]
    #[ivars = TitleIvars]
    pub(super) struct TitleView;

    impl TitleView {
        #[unsafe(method(isFlipped))]
        fn is_flipped(&self) -> bool {
            true
        }

        #[unsafe(method(intrinsicContentSize))]
        fn intrinsic_content_size(&self) -> NSSize {
            NSSize::new(self.ivars().width.get(), unsafe { NSViewNoIntrinsicMetric })
        }

        // Line boxes carry descender space, so centring them leaves the digits high.
        #[unsafe(method(drawRect:))]
        fn draw_rect(&self, _dirty: NSRect) {
            let Ok(lines) = self.ivars().lines.try_borrow() else {
                return;
            };
            if lines.is_empty() {
                return;
            }
            let bounds = self.bounds();
            let font = title_font();
            let line_span = TITLE_LINE_HEIGHT * (lines.len() - 1) as f64;
            let centered = (bounds.size.height + font.capHeight() - line_span) / 2.0;
            let last_baseline = bounds.size.height + font.descender();
            let scale = self.window().map_or(2.0, |window| window.backingScaleFactor());
            let mut baseline = (centered.min(last_baseline - line_span) * scale).round() / scale;
            for line in lines.iter() {
                let width = line.size().width;
                line.drawWithRect_options_context(
                    NSRect::new(
                        NSPoint::new(bounds.size.width - width, baseline),
                        NSSize::new(width, 0.0),
                    ),
                    NSStringDrawingOptions::empty(),
                    None,
                );
                baseline += TITLE_LINE_HEIGHT;
            }
        }
    }
);

impl TitleView {
    fn new(mtm: MainThreadMarker) -> Retained<Self> {
        let this = Self::alloc(mtm).set_ivars(TitleIvars {
            lines: RefCell::new(Vec::new()),
            width: Cell::new(TITLE_MIN_WIDTH),
        });
        unsafe { msg_send![super(this), initWithFrame: NSRect::ZERO] }
    }

    fn set_title(&self, title: &str) -> bool {
        let was_hidden = self.isHidden();
        let previous_width = self.ivars().width.get();
        let lines: Vec<_> = if title.is_empty() {
            Vec::new()
        } else {
            let attributes = title_attributes();
            title
                .split('\n')
                .map(|line| unsafe {
                    NSAttributedString::initWithString_attributes(
                        NSAttributedString::alloc(),
                        &NSString::from_str(line),
                        Some(&attributes),
                    )
                })
                .collect()
        };
        let text_width = lines
            .iter()
            .map(|line| line.size().width.ceil())
            .fold(0.0, f64::max);
        let width = TITLE_MIN_WIDTH.max(text_width);
        if let Ok(mut current) = self.ivars().lines.try_borrow_mut() {
            *current = lines;
        }
        self.setNeedsDisplay(true);
        self.ivars().width.set(width);
        self.setHidden(title.is_empty());
        let width_changed = width != previous_width;
        if width_changed {
            self.invalidateIntrinsicContentSize();
        }
        was_hidden != self.isHidden() || width_changed
    }
}

fn title_font() -> Retained<NSFont> {
    NSFont::monospacedDigitSystemFontOfSize_weight(TITLE_FONT_SIZE, unsafe { NSFontWeightRegular })
}

fn title_attributes() -> Retained<NSDictionary<NSAttributedStringKey, AnyObject>> {
    let font = title_font();
    let color = NSColor::labelColor();
    let keys: [&NSAttributedStringKey; 2] =
        unsafe { [NSFontAttributeName, NSForegroundColorAttributeName] };
    let values: [&AnyObject; 2] = [&font, &color];
    NSDictionary::from_slices(&keys, &values)
}
