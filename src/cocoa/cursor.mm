#include "cursor.hpp"

#import <AppKit/AppKit.h>

namespace qs::cocoa {

namespace {

constexpr auto POINTER_EVENTS = NSEventMaskMouseMoved | NSEventMaskLeftMouseDragged
                              | NSEventMaskRightMouseDragged | NSEventMaskOtherMouseDragged;

} // namespace

Cursor::Cursor(QObject* parent): QObject(parent) { this->install(); }

Cursor::~Cursor() { this->remove(); }

void Cursor::setActive(bool active) {
	if (active == this->active()) return;

	if (active) {
		this->install();
	} else {
		this->remove();
	}

	emit this->activeChanged();
}

void Cursor::install() {
	if (this->mGlobalMonitor != nullptr) return;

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

	// Known before the first move, so a follower starts where the pointer is --
	// and, after a spell inactive, not where it was when it stopped.
	this->update();
}

void Cursor::remove() {
	if (this->mGlobalMonitor != nullptr) [NSEvent removeMonitor:static_cast<id>(this->mGlobalMonitor)];
	if (this->mLocalMonitor != nullptr) [NSEvent removeMonitor:static_cast<id>(this->mLocalMonitor)];
	this->mGlobalMonitor = nullptr;
	this->mLocalMonitor = nullptr;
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
