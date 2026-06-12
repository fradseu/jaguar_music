import 'package:home_widget/home_widget.dart';

@pragma('vm:entry-point')
void jaguarWidgetCallback(Uri? uri) {
  if (uri == null) return;

  switch (uri.toString()) {
    case 'home_widget://play_pause':
      HomeWidget.saveWidgetData('widget_action', 'play_pause');
    case 'home_widget://next':
      HomeWidget.saveWidgetData('widget_action', 'next');
    case 'home_widget://prev':
      HomeWidget.saveWidgetData('widget_action', 'prev');
  }
}
