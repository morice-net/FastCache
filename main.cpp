
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>

#if !defined Q_OS_ANDROID
#include <QtWebEngineQuick/qtwebenginequickglobal.h>
#endif

#include "appconfig.h"

int main(int argc, char *argv[])
{

#if !defined Q_OS_ANDROID
    QtWebEngineQuick::initialize();
#endif

    QCoreApplication::setOrganizationName("QtProject");
    QCoreApplication::setApplicationName("FastCache");
    QGuiApplication app(argc, argv);
    QQmlApplicationEngine engine;

    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,
                     &app, []() { QCoreApplication::exit(-1); },
                     Qt::QueuedConnection);

    AppConfig::load();
    engine.rootContext()->setContextProperty("googleMapsApiKey", AppConfig::googleMapsApiKey());
    engine.rootContext()->setContextProperty("googleGeocodeApiKey", AppConfig::googleGeocodeApiKey());

    engine.loadFromModule("FastCache", "Main");
    return app.exec();
}



