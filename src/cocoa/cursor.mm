#include "cursor.hpp"

#import <AppKit/AppKit.h>

namespace qs::cocoa {

namespace {

constexpr auto POINTER_EVENTS = NSEventMaskMouseMoved | NSEventMaskLeftMouseDragged
                              | NSEventMaskRightMouseDragged | NSEventMaskOtherMouseDragged;

} // namespace

Cursor::Cursor(QObject* parent): QObject(parent) {
	// As in FocusGrab, the monitors are not retained: AppKit holds them until
	// removeMonitor:, and this file is not built with ARC.
	id global = [NSEvent addGlobalMonitorForEventsMatchingMask:POINTER_EVENTS
	                                                      handler:^(NSEvent*) { this->update(); }];

	id local = [NSEvent addLocalMonitorForEventsMatchingMask:POINTER_EVENTS
	                                                    handler:^NSEvent*(NSEvent* event) {
		                                                    this->update();
		                                                    return event;
	                                                    }];

	this->mGlobalMonitor = static_cast<void*>(global);
	this->mLocalMonitor = static_cast<void*>(local);

	// Known before the first move, so a follower starts where the pointer is.
	this->update();
}

Cursor::~Cursor() {
	if (this->mGlobalMonitor != nullptr) [NSEvent removeMonitor:static_cast<id>(this->mGlobalMonitor)];
	if (this->mLocalMonitor != nullptr) [NSEvent removeMonitor:static_cast<id>(this->mLocalMonitor)];
}

void Cursor::update() {
	// NSEvent.mouseLocation is in Cocoa's global space: origin at the bottom
	// left of the primary screen (the first in NSScreen.screens, the one with
	// the menu bar), y growing up. Qt's is flipped about that screen's height.
	auto location = NSEvent.mouseLocation;
	auto* primary = NSScreen.screens.firstObject;
	auto top = primary != nil ? NSMaxY(primary.frame) : 0.0;
	auto position = QPointF(location.x, top - location.y);

	if (position == this->mPosition) return;
	this->mPosition = position;
	emit this->positionChanged();
}

} // namespace qs::cocoa
