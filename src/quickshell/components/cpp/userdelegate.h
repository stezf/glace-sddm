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
    Q_PROPERTY(QString userName READ userName WRITE setUserName NOTIFY userNameChanged)
    Q_PROPERTY(bool capsLockActive READ capsLockActive NOTIFY capsLockActiveChanged)

public:
    explicit UserDelegate(QObject *parent = nullptr);
    QString name() const;
    QString icon() const;
    QString userName() const;
    bool capsLockActive() const;

public slots:
    void setUserName(const QString &userName);

signals:
    void nameChanged();
    void iconChanged();
    void userNameChanged();
    void capsLockActiveChanged();

private:
    QString m_name;
    QString m_icon;
    QString m_userName;
    bool m_capsLockActive;
    void resolveUser();
    QString resolveHomeDir(const QString &user) const;
    QString resolveAvatarForUser(const QString &user) const;
};

#endif // USERDELEGATE_H
