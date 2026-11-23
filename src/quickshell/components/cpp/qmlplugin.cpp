#include "qmlplugin.h"
#include "userdelegate.h"
#include "pamauthenticator.h"

#include <QQmlEngine>

void QmlPlugin::registerTypes(const char *uri)
{
    Q_ASSERT(uri == QLatin1String("com.glace.userdelegate"));
    qmlRegisterType<UserDelegate>(uri, 1, 0, "UserDelegate");
    qmlRegisterType<PamAuthenticator>(uri, 1, 0, "PamAuthenticator");
}
