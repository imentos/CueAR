import SceneKit

public struct SceneFactory {
    public static func makeBaseScene() -> SCNScene {
        let scene = SCNScene()
        // Simple ambient light for visibility
        let light = SCNLight()
        light.type = .ambient
        light.intensity = 1000
        let lightNode = SCNNode()
        lightNode.light = light
        scene.rootNode.addChildNode(lightNode)
        return scene
    }
}
