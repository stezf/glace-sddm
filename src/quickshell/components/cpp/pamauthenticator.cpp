#include "pamauthenticator.h"

#include <QDebug>
#include <cstring>
#include <cstdlib>

PamAuthenticator::PamAuthenticator(QObject *parent)
    : QObject(parent)
{
}

int PamAuthenticator::conv_func(int num_msg, const struct pam_message **msgm,
                                struct pam_response **response, void *appdata_ptr)
{
    const char *password = static_cast<const char *>(appdata_ptr);

    struct pam_response *resp =
        (struct pam_response *)calloc((size_t)num_msg, sizeof(struct pam_response));
    if (!resp)
        return PAM_BUF_ERR;

    for (int i = 0; i < num_msg; ++i) {
        resp[i].resp_retcode = 0;
        int style = msgm[i]->msg_style;
        if (style == PAM_PROMPT_ECHO_OFF || style == PAM_PROMPT_ECHO_ON) {
            resp[i].resp = strdup(password ? password : "");
        } else {
            resp[i].resp = nullptr;
        }
    }

    *response = resp;
    return PAM_SUCCESS;
}

bool PamAuthenticator::authenticate(const QString &username, const QString &password)
{
    if (m_authenticationInProgress)
        return false;

    QByteArray userBa = username.toLocal8Bit();
    QByteArray passBa = password.toLocal8Bit();

    m_authenticationInProgress = true;
    emit authenticationInProgressChanged();

    struct pam_conv conv = {
        PamAuthenticator::conv_func,
        static_cast<void *>(const_cast<char *>(passBa.constData()))
    };

    pam_handle_t *pamh = nullptr;
    int retval = pam_start("sddm", userBa.constData(), &conv, &pamh);
    auto finish = [&](int resultCode, bool success, const QString &message) {
        if (pamh)
            pam_end(pamh, resultCode);
        m_authenticationInProgress = false;
        emit authenticationInProgressChanged();
        emit authenticationResult(success, message);
        return success;
    };

    if (retval != PAM_SUCCESS) {
        return finish(retval, false,
                      QString("pam_start falló: %1")
                          .arg(pamh ? pam_strerror(pamh, retval) : QString("sin manejador PAM")));
    }

    // 1. Autenticar credenciales
    retval = pam_authenticate(pamh, 0);
    if (retval != PAM_SUCCESS) {
        return finish(retval, false,
                      QString("Contraseña incorrecta: %1").arg(pam_strerror(pamh, retval)));
    }

    // 2. Verificar gestión de cuenta (expiración, acceso, etc.)
    retval = pam_acct_mgmt(pamh, 0);
    if (retval != PAM_SUCCESS) {
        return finish(retval, false,
                      QString("Cuenta no válida: %1").arg(pam_strerror(pamh, retval)));
    }

    return finish(PAM_SUCCESS, true,
                  QString("Autenticación exitosa para %1").arg(username));
}
