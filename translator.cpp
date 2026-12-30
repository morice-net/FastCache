#include "translator.h"
#include <QDebug>

#ifdef Q_OS_ANDROID
#include <QCoreApplication>
#include <QJniObject>

static void send(const char *action, const char *extra, const QString &texte)
{
    QJniObject intent("android/content/Intent", "(Ljava/lang/String;)V",
                      QJniObject::fromString(action).object<jstring>());

    intent.callObjectMethod("setType",
                            "(Ljava/lang/String;)Landroid/content/Intent;",
                            QJniObject::fromString("text/plain").object<jstring>());

    intent.callObjectMethod("putExtra",
                            "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;",
                            QJniObject::fromString(extra).object<jstring>(),
                            QJniObject::fromString(texte).object<jstring>());

    intent.callObjectMethod("setPackage",
                            "(Ljava/lang/String;)Landroid/content/Intent;",
                            QJniObject::fromString("com.google.android.apps.translate").object<jstring>());

    QJniObject contexte = QNativeInterface::QAndroidApplication::context();
    contexte.callMethod<void>("startActivity", "(Landroid/content/Intent;)V",
                              intent.object());
}
#endif

void Translator::traduct(const QString &texte){

#ifdef Q_OS_ANDROID
    send("android.intent.action.SEND", "android.intent.extra.TEXT", texte);
#endif
}

void Translator::popup(const QString &texte){

#ifdef Q_OS_ANDROID
    send("android.intent.action.PROCESS_TEXT",
         "android.intent.extra.PROCESS_TEXT", texte);
#endif
}