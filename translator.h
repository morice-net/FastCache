#ifndef TRANSLATOR_H
#define TRANSLATOR_H

#include <QObject>
#include <QString>
#include <QtQml/qqmlregistration.h>

class Translator : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    explicit Translator(QObject *parent = nullptr) : QObject(parent) {}

    Q_INVOKABLE void traduct(const QString &texte);
    Q_INVOKABLE void popup(const QString &texte);
};

#endif