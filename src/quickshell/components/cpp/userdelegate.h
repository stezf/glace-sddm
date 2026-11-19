#ifndef USERDELEGATE_H
#define USERDELEGATE_H

#include <QObject>
#include <QString>

class UserDelegate : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString name READ name NOTIFY nameChanged)
    Q_PROPERTY(QString icon READ icon NOTIFY iconChanged)

public:
    explicit UserDelegate(QObject *parent = nullptr);
    QString name() const;
    QString icon() const;

signals:
    void nameChanged();
    void iconChanged();

private:
    QString m_name;
    QString m_icon;
    void resolveUser();
};

#endif // USERDELEGATE_H
