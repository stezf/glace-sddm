#ifndef PAMAUTHENTICATOR_H
#define PAMAUTHENTICATOR_H

#include <QObject>
#include <QString>
#include <security/pam_appl.h>

class PamAuthenticator : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool authenticationInProgress READ authenticationInProgress NOTIFY authenticationInProgressChanged)
public:
    explicit PamAuthenticator(QObject *parent = nullptr);

    /// Autentica al usuario contra PAM del sistema (servicio "sddm").
    /// Devuelve true si las credenciales son válidas.
    Q_INVOKABLE bool authenticate(const QString &username, const QString &password);

    bool authenticationInProgress() const { return m_authenticationInProgress; }

signals:
    /// Emitido al terminar la autenticación: (éxito, mensaje descriptivo)
    void authenticationResult(bool success, const QString &message);
    void authenticationInProgressChanged();

private:
    bool m_authenticationInProgress = false;
    /// Función de conversación PAM: inyecta la contraseña en los prompts ECHO_OFF.
    static int conv_func(int num_msg, const struct pam_message **msgm,
                         struct pam_response **response, void *appdata_ptr);
};

#endif // PAMAUTHENTICATOR_H
