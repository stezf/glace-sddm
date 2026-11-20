#include "userdelegate.h"

#include <QProcessEnvironment>
#include <QDir>
#include <QFileInfo>
#include <QDebug>
#include <QTextStream>
#include <QFile>
#include <unistd.h>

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

bool UserDelegate::capsLockActive() const
{
    return m_capsLockActive;
}

void UserDelegate::resolveUser()
{
    // Resolver nombre de usuario actual
    QString user = QProcessEnvironment::systemEnvironment().value("USER");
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
    if (user.isEmpty()) {
        user = "Usuario";
    }
    m_name = user;

    // Resolver ruta del avatar (candidatos comunes en Linux)
    QStringList avatarCandidates = {
        QString("/var/lib/AccountsService/icons/%1").arg(user),
        QDir::homePath() + "/.face.icon",
        QDir::homePath() + "/.face"
    };

    for (const QString &path : avatarCandidates) {
        if (QFileInfo::exists(path)) {
            m_icon = path;
            break;
        }
    }

    qDebug() << "UserDelegate: name =" << m_name << "icon =" << m_icon;

    emit nameChanged();
    emit iconChanged();
}
