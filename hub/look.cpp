#include "look.h"
#include <QIcon>
#include <QUrl>
#include <QWindow>
#ifdef HAVE_KWINDOWSYSTEM
#include <KWindowEffects>
#endif

bool Look::blurAvailable()
{
#ifdef HAVE_KWINDOWSYSTEM
    return KWindowEffects::isEffectAvailable(KWindowEffects::BlurBehind);
#else
    return false;
#endif
}

void Look::attach(QWindow *window) const
{
#ifdef HAVE_KWINDOWSYSTEM
    if (m_glass && window)
        KWindowEffects::enableBlurBehind(window, true);
#else
    Q_UNUSED(window)
#endif
}

QString Look::icon(const QStringList &names) const
{
    for (const QString &n : names) {
        if (n.startsWith(QLatin1Char('/')))
            return QUrl::fromLocalFile(n).toString();
        if (!n.isEmpty() && QIcon::hasThemeIcon(n))
            return n;
    }
    return QString();
}
