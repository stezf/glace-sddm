#include "userdelegate.h"

#include <QProcessEnvironment>
#include <QDir>
#include <QFileInfo>
#include <QDebug>
#include <QTextStream>
#include <QFile>
#include <unistd.h>
#include <pwd.h>

UserDelegate::UserDelegate(QObject *parent)
    : QObject(parent)
    , m_capsLockActive(false)
{
    resolveUser();
}

QString UserDelegate::name() const
{
    return m_name;
}

QString UserDelegate::icon() const
{
    return m_icon;
}

QString UserDelegate::userName() const
{
    return m_userName;
}

bool UserDelegate::capsLockActive() const
{
    return m_capsLockActive;
}

void UserDelegate::setUserName(const QString &userName)
{
    if (m_userName == userName)
        return;

    m_userName = userName;
    resolveUser();
    emit userNameChanged();
}

void UserDelegate::resolveUser()
{
    QString user = m_userName;

    // Si no se nos pasa un usuario explícito, intentar deducirlo del entorno
    if (user.isEmpty()) {
        user = QProcessEnvironment::systemEnvironment().value("USER");
        if (user.isEmpty()) {
            // Fallback: leer /etc/passwd para el usuario con UID actual
            QFile passwdFile("/etc/passwd");
            if (passwdFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
                QTextStream in(&passwdFile);
                while (!in.atEnd()) {
                    QString line = in.readLine();
                    QStringList parts = line.split(":");
                    if (parts.size() >= 3 && parts[2].toInt() == getuid()) {
                        user = parts[0];
                        break;
                    }
                }
                passwdFile.close();
            }
        }
    }

    if (user.isEmpty()) {
        user = "Usuario";
    }
    m_name = user;

    // Resolver ruta del avatar para el usuario objetivo
    m_icon = resolveAvatarForUser(user);

    qDebug() << "UserDelegate: userName =" << m_userName << "name =" << m_name << "icon =" << m_icon;

    emit nameChanged();
    emit iconChanged();
}

QString UserDelegate::resolveHomeDir(const QString &user) const
{
    // Leer /etc/passwd para obtener el home del usuario objetivo (no confiar
    // en QDir::homePath(), que devuelve el home del proceso greeter: sddm/root).
    QFile passwdFile("/etc/passwd");
    if (passwdFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        QTextStream in(&passwdFile);
        while (!in.atEnd()) {
            QString line = in.readLine();
            QStringList parts = line.split(":");
            // formato: nombre:contraseña:UID:GID:comentario:home:shell
            if (parts.size() >= 6 && parts[0] == user) {
                return parts[5];
            }
        }
        passwdFile.close();
    }
    return QString();
}

QString UserDelegate::resolveAvatarForUser(const QString &user) const
{
    if (user.isEmpty() || user == "Usuario")
        return QString();

    QStringList candidates;

    // 1. AccountsService (común en entornos de escritorio)
    candidates.append(QString("/var/lib/AccountsService/icons/%1").arg(user));

    // 2. Archivos clásicos en el home del usuario objetivo
    QString home = resolveHomeDir(user);
    if (!home.isEmpty()) {
        candidates.append(home + "/.face.icon");
        candidates.append(home + "/.face");
    }

    for (const QString &path : candidates) {
        if (QFileInfo::exists(path) && QFileInfo(path).isReadable()) {
            return path;
        }
    }

    return QString();
}
