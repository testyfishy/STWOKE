import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    for context in connectionOptions.urlContexts {
      if AppDelegate.handleIncomingDeepLink(context.url) {
        break
      }
    }
    super.scene(scene, willConnectTo: session, options: connectionOptions)
  }

  override func sceneDidDisconnect(_ scene: UIScene) {
    AppDelegate.handleSceneDisconnect()
    super.sceneDidDisconnect(scene)
  }

  override func scene(
    _ scene: UIScene,
    openURLContexts URLContexts: Set<UIOpenURLContext>
  ) {
    var unhandledContexts = Set<UIOpenURLContext>()
    for context in URLContexts {
      if !AppDelegate.handleIncomingDeepLink(context.url) {
        unhandledContexts.insert(context)
      }
    }
    if !unhandledContexts.isEmpty {
      super.scene(scene, openURLContexts: unhandledContexts)
    }
  }
}
