#include "MainWindow.h"

#include <QApplication>

int main(int argc, char *argv[]) {
    QApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("SrtRenamer"));
    app.setOrganizationName(QStringLiteral("LocalTools"));

    MainWindow window;
    window.show();
    return app.exec();
}
