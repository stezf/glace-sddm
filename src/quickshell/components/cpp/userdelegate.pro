QT += quick

TARGET = com.glace.userdelegate
TEMPLATE = lib

CONFIG += plugin

SOURCES += userdelegate.cpp \
           qmlplugin.cpp \
           pamauthenticator.cpp

HEADERS += userdelegate.h \
           qmlplugin.h \
           pamauthenticator.h

LIBS += -lpam -lpam_misc
