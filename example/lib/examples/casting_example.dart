import 'package:flutter/material.dart';
import 'package:advanced_media_player/advanced_media_player.dart';

/// Example demonstrating casting functionality (Chromecast/AirPlay)
class CastingExample extends StatefulWidget {
  const CastingExample({Key? key}) : super(key: key);

  @override
  State<CastingExample> createState() => _CastingExampleState();
}

class _CastingExampleState extends State<CastingExample> {
  late AdvancedMediaPlayerController _controller;
  List<CastDevice> _availableDevices = [];
  CastDevice? _connectedDevice;
  CastState _castState = CastState.notConnected;
  bool _isDiscovering = false;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    // Create controller with casting configuration
    _controller = AdvancedMediaPlayerController(
      castConfig: const CastConfiguration(
        autoDiscovery: true,
        discoveryTimeout: Duration(seconds: 10),
        resumeLocalOnDisconnect: true,
        preservePositionOnCast: true,
      ),
    );

    // Register cast providers
    // Note: In a real app, you would only register providers for supported platforms
    _controller.registerCastProvider(
      CastDeviceType.chromecast,
      ChromecastProvider(),
    );
    _controller.registerCastProvider(
      CastDeviceType.airplay,
      AirPlayProvider(),
    );

    // Set platform player (use factory in real app)
    final platformPlayer = MockPlatformPlayer();
    _controller.setPlatformPlayer(platformPlayer);

    // Initialize with media source
    final source = NetworkMediaSource(
      'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
      title: 'Big Buck Bunny',
    );

    await _controller.initialize(
      source,
      config: const PlayerConfiguration(
        autoPlay: true,
      ),
    );

    // Listen to cast state changes
    _controller.castStateStream?.listen((state) {
      setState(() {
        _castState = state;
        _connectedDevice = _controller.connectedCastDevice;
      });
    });

    // Listen to device list updates
    _controller.castDeviceListStream?.listen((devices) {
      setState(() {
        _availableDevices = devices;
        _isDiscovering = false;
      });
    });
  }

  Future<void> _discoverDevices() async {
    setState(() {
      _isDiscovering = true;
    });

    try {
      final devices = await _controller.discoverCastDevices();
      setState(() {
        _availableDevices = devices;
        _isDiscovering = false;
      });
    } catch (e) {
      setState(() {
        _isDiscovering = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to discover devices: $e')),
        );
      }
    }
  }

  Future<void> _connectToDevice(CastDevice device) async {
    try {
      await _controller.startCasting(device);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Connected to ${device.name}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to connect: $e')),
        );
      }
    }
  }

  Future<void> _disconnectFromDevice() async {
    try {
      await _controller.stopCasting();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Disconnected from cast device')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to disconnect: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Casting Example'),
        actions: [
          // Cast button
          IconButton(
            icon: Icon(
              _controller.isCasting ? Icons.cast_connected : Icons.cast,
              color: _controller.isCasting ? Colors.blue : null,
            ),
            onPressed: () {
              _showCastDialog();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Video player
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Container(
              color: Colors.black,
              child: _controller.isCasting
                  ? _buildCastingOverlay()
                  : AdvancedMediaPlayer(controller: _controller),
            ),
          ),

          // Cast status
          if (_controller.isCasting)
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.blue.shade50,
              child: Row(
                children: [
                  const Icon(Icons.cast_connected, color: Colors.blue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Casting to ${_connectedDevice?.name ?? "Unknown"}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'State: ${_castState.toString().split('.').last}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.stop),
                    onPressed: _disconnectFromDevice,
                    tooltip: 'Stop casting',
                  ),
                ],
              ),
            ),

          // Controls
          Expanded(
            child: _buildControls(),
          ),
        ],
      ),
    );
  }

  Widget _buildCastingOverlay() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.cast_connected,
            size: 64,
            color: Colors.white,
          ),
          const SizedBox(height: 16),
          Text(
            'Casting to ${_connectedDevice?.name ?? "Unknown"}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _castState.toString().split('.').last,
            style: TextStyle(
              color: Colors.grey.shade300,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Casting Controls',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          // Discover devices button
          ElevatedButton.icon(
            onPressed: _isDiscovering ? null : _discoverDevices,
            icon: _isDiscovering
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.search),
            label: Text(_isDiscovering ? 'Discovering...' : 'Discover Devices'),
          ),

          const SizedBox(height: 16),

          // Available devices list
          if (_availableDevices.isNotEmpty) ...[
            const Text(
              'Available Devices:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: _availableDevices.length,
                itemBuilder: (context, index) {
                  final device = _availableDevices[index];
                  final isConnected = _connectedDevice?.id == device.id;

                  return Card(
                    color: isConnected ? Colors.blue.shade50 : null,
                    child: ListTile(
                      leading: Icon(
                        device.type == CastDeviceType.chromecast
                            ? Icons.cast
                            : Icons.airplay,
                        color: isConnected ? Colors.blue : null,
                      ),
                      title: Text(device.name),
                      subtitle: Text(
                        device.type.toString().split('.').last,
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: isConnected
                          ? const Icon(Icons.check_circle, color: Colors.blue)
                          : null,
                      onTap: isConnected ? null : () => _connectToDevice(device),
                    ),
                  );
                },
              ),
            ),
          ] else if (!_isDiscovering) ...[
            const Center(
              child: Text(
                'No devices found.\nTap "Discover Devices" to search.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showCastDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cast'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_controller.isCasting) ...[
              ListTile(
                leading: const Icon(Icons.cast_connected),
                title: Text(_connectedDevice?.name ?? 'Unknown'),
                subtitle: const Text('Connected'),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _disconnectFromDevice();
                },
                child: const Text('Disconnect'),
              ),
            ] else ...[
              const Text('No active cast session'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _discoverDevices();
                },
                child: const Text('Discover Devices'),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
