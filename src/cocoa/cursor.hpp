#pragma once

#include <qobject.h>
#include <qpoint.h>
#include <qqmlintegration.h>
#include <qtmetamacros.h>
#include <qtypes.h>

namespace qs::cocoa {

/// The pointer's position on the desktop, for things that follow it.
///
/// In the coordinates ShellScreen's x/y use: points, origin at the top left of
/// the primary screen, y growing down. Fractional, as NSEvent reports it.
///
/// Event driven rather than polled: NSEvent monitors report every move and drag,
/// whether it lands on another application (global monitor) or on one of the
/// shell's own windows (local monitor). Watching other applications' pointer
/// movement needs no TCC grant -- only their key events would.
class Cursor: public QObject {
	Q_OBJECT;
	QML_NAMED_ELEMENT(Cursor);
	QML_SINGLETON;
	// clang-format off
	Q_PROPERTY(qreal x READ x NOTIFY positionChanged);
	Q_PROPERTY(qreal y READ y NOTIFY positionChanged);
	Q_PROPERTY(QPointF position READ position NOTIFY positionChanged);
	// clang-format on

public:
	explicit Cursor(QObject* parent = nullptr);
	~Cursor() override;
	Q_DISABLE_COPY_MOVE(Cursor);

	[[nodiscard]] qreal x() const { return this->mPosition.x(); }
	[[nodiscard]] qreal y() const { return this->mPosition.y(); }
	[[nodiscard]] QPointF position() const { return this->mPosition; }

signals:
	void positionChanged();

private:
	void update();

	QPointF mPosition;
	void* mGlobalMonitor = nullptr;
	void* mLocalMonitor = nullptr;
};

} // namespace qs::cocoa
