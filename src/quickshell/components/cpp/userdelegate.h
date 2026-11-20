#ifndef USERDELEGATE_H
#define USERDELEGATE_H

#include <QObject>
#include <QString>
#include <QGuiApplication>

class UserDelegate : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString name READ name NOTIFY nameChanged)
    Q_PROPERTY(QString icon READ icon NOTIFY iconChanged)
    Q_PROPERTY(bool capsLockActive READ capsLockActive NOTIFY capsLockActiveChanged)

public:
    explicit UserDelegate(QObject *parent = nullptr);
    QString name() const;
    QString icon() const;
    bool capsLockActive() const;

signals:
    void nameChanged();
    void iconChanged();
    void capsLockActiveChanged();

private:
    QString m_name;
    QString m_icon;
    bool m_capsLockActive;
    void resolveUser();
};

#endif // USERDELEGATE_H
