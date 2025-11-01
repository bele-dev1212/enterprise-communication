// widgets/call_controls.dart
import 'package:flutter/material.dart';

class CallControls extends StatefulWidget {
  final dynamic agoraEngine; // Changed from RtcEngine to dynamic
  final VoidCallback onCallEnd;
  final VoidCallback onSwitchCamera;
  final bool isVideoCall;

  const CallControls({
    Key? key,
    required this.agoraEngine,
    required this.onCallEnd,
    required this.onSwitchCamera,
    this.isVideoCall = true,
  }) : super(key: key);

  @override
  State<CallControls> createState() => _CallControlsState();
}

class _CallControlsState extends State<CallControls> {
  // Control states
  bool _isMuted = false;
  bool _isVideoEnabled = true;
  bool _isSpeakerEnabled = true;
  bool _isFrontCamera = true;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.7),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Microphone toggle button
          _buildControlButton(
            icon: _isMuted ? Icons.mic_off : Icons.mic,
            backgroundColor: _isMuted ? Colors.red : Colors.white24,
            onPressed: _toggleMicrophone,
            tooltip: _isMuted ? 'Unmute' : 'Mute',
          ),

          // Video toggle button (only for video calls)
          if (widget.isVideoCall)
            _buildControlButton(
              icon: _isVideoEnabled ? Icons.videocam : Icons.videocam_off,
              backgroundColor: _isVideoEnabled ? Colors.white24 : Colors.red,
              onPressed: _toggleVideo,
              tooltip: _isVideoEnabled ? 'Turn off camera' : 'Turn on camera',
            ),

          // Camera switch button (only for video calls)
          if (widget.isVideoCall)
            _buildControlButton(
              icon: Icons.cameraswitch,
              backgroundColor: Colors.white24,
              onPressed: _switchCamera,
              tooltip: 'Switch camera',
            ),

          // Speaker toggle button
          _buildControlButton(
            icon: _isSpeakerEnabled ? Icons.volume_up : Icons.volume_off,
            backgroundColor: Colors.white24,
            onPressed: _toggleSpeaker,
            tooltip: _isSpeakerEnabled ? 'Speaker on' : 'Speaker off',
          ),

          // End call button
          _buildControlButton(
            icon: Icons.call_end,
            backgroundColor: Colors.red,
            onPressed: widget.onCallEnd,
            tooltip: 'End call',
            isEndCall: true,
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required Color backgroundColor,
    required VoidCallback onPressed,
    required String tooltip,
    bool isEndCall = false,
  }) {
    return Container(
      width: isEndCall ? 60 : 50,
      height: isEndCall ? 60 : 50,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.white, size: isEndCall ? 30 : 24),
        onPressed: onPressed,
        tooltip: tooltip,
      ),
    );
  }

  Future<void> _toggleMicrophone() async {
    try {
      // For agora_rtc_rawdata, you'll need to implement audio control
      // This is a placeholder implementation
      print('Toggling microphone: ${!_isMuted}');

      setState(() {
        _isMuted = !_isMuted;
      });

      // TODO: Implement actual audio control with raw data
      // await widget.agoraEngine.muteLocalAudioStream(!_isMuted);
    } catch (e) {
      print('Error toggling microphone: $e');
      _showErrorSnackbar('Failed to toggle microphone');
    }
  }

  Future<void> _toggleVideo() async {
    try {
      // For agora_rtc_rawdata, you'll need to implement video control
      // This is a placeholder implementation
      print('Toggling video: ${!_isVideoEnabled}');

      setState(() {
        _isVideoEnabled = !_isVideoEnabled;
      });

      // TODO: Implement actual video control with raw data
      // await widget.agoraEngine.muteLocalVideoStream(!_isVideoEnabled);
    } catch (e) {
      print('Error toggling video: $e');
      _showErrorSnackbar('Failed to toggle video');
    }
  }

  Future<void> _switchCamera() async {
    try {
      // For agora_rtc_rawdata, you'll need to implement camera switching
      // This is a placeholder implementation
      print('Switching camera');

      setState(() {
        _isFrontCamera = !_isFrontCamera;
      });

      widget.onSwitchCamera();

      // TODO: Implement actual camera switching with raw data
      // await widget.agoraEngine.switchCamera();
    } catch (e) {
      print('Error switching camera: $e');
      _showErrorSnackbar('Failed to switch camera');
    }
  }

  Future<void> _toggleSpeaker() async {
    try {
      // For agora_rtc_rawdata, you'll need to implement speaker control
      // This is a placeholder implementation
      print('Toggling speaker: ${!_isSpeakerEnabled}');

      setState(() {
        _isSpeakerEnabled = !_isSpeakerEnabled;
      });

      // TODO: Implement actual speaker control with raw data
      // await widget.agoraEngine.setEnableSpeakerphone(!_isSpeakerEnabled);
    } catch (e) {
      print('Error toggling speaker: $e');
      _showErrorSnackbar('Failed to toggle speaker');
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

// Enhanced call controls with additional features
class EnhancedCallControls extends StatefulWidget {
  final dynamic agoraEngine; // Changed from RtcEngine to dynamic
  final VoidCallback onCallEnd;
  final VoidCallback onSwitchCamera;
  final VoidCallback? onScreenShare;
  final VoidCallback? onRecordCall;
  final bool isVideoCall;

  const EnhancedCallControls({
    Key? key,
    required this.agoraEngine,
    required this.onCallEnd,
    required this.onSwitchCamera,
    this.onScreenShare,
    this.onRecordCall,
    this.isVideoCall = true,
  }) : super(key: key);

  @override
  State<EnhancedCallControls> createState() => _EnhancedCallControlsState();
}

class _EnhancedCallControlsState extends State<EnhancedCallControls> {
  bool _isMuted = false;
  bool _isVideoEnabled = true;
  bool _isSpeakerEnabled = true;
  bool _isScreenSharing = false;
  bool _isRecording = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withOpacity(0.3),
            Colors.black.withOpacity(0.7),
          ],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top row - additional controls
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Screen share button
              if (widget.onScreenShare != null)
                _buildEnhancedButton(
                  icon: _isScreenSharing
                      ? Icons.stop_screen_share
                      : Icons.screen_share,
                  label: _isScreenSharing ? 'Stop Share' : 'Share',
                  onPressed: _toggleScreenShare,
                  isActive: _isScreenSharing,
                ),

              // Record button
              if (widget.onRecordCall != null)
                _buildEnhancedButton(
                  icon: _isRecording ? Icons.stop : Icons.fiber_manual_record,
                  label: _isRecording ? 'Stop Rec' : 'Record',
                  onPressed: _toggleRecording,
                  isActive: _isRecording,
                ),
            ],
          ),

          const SizedBox(height: 15),

          // Main controls row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Microphone
              _buildEnhancedButton(
                icon: _isMuted ? Icons.mic_off : Icons.mic,
                label: _isMuted ? 'Unmute' : 'Mute',
                onPressed: _toggleMicrophone,
                isActive: !_isMuted,
              ),

              // Video (for video calls)
              if (widget.isVideoCall)
                _buildEnhancedButton(
                  icon: _isVideoEnabled ? Icons.videocam : Icons.videocam_off,
                  label: _isVideoEnabled ? 'Video On' : 'Video Off',
                  onPressed: _toggleVideo,
                  isActive: _isVideoEnabled,
                ),

              // Camera switch (for video calls)
              if (widget.isVideoCall)
                _buildEnhancedButton(
                  icon: Icons.cameraswitch,
                  label: 'Flip',
                  onPressed: _switchCamera,
                  isActive: true,
                ),

              // Speaker
              _buildEnhancedButton(
                icon: _isSpeakerEnabled ? Icons.volume_up : Icons.volume_off,
                label: _isSpeakerEnabled ? 'Speaker' : 'Phone',
                onPressed: _toggleSpeaker,
                isActive: _isSpeakerEnabled,
              ),

              // End call
              Container(
                width: 65,
                height: 65,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 6,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.call_end,
                    color: Colors.white,
                    size: 30,
                  ),
                  onPressed: widget.onCallEnd,
                  tooltip: 'End call',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEnhancedButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    required bool isActive,
  }) {
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: isActive ? Colors.blue : Colors.white24,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: IconButton(
            icon: Icon(icon, color: Colors.white, size: 22),
            onPressed: onPressed,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Future<void> _toggleMicrophone() async {
    try {
      // Placeholder implementation for raw data
      print('Toggling microphone: ${!_isMuted}');

      setState(() {
        _isMuted = !_isMuted;
      });

      // TODO: Implement with agora_rtc_rawdata
      // await widget.agoraEngine.muteLocalAudioStream(!_isMuted);
    } catch (e) {
      print('Error toggling microphone: $e');
    }
  }

  Future<void> _toggleVideo() async {
    try {
      // Placeholder implementation for raw data
      print('Toggling video: ${!_isVideoEnabled}');

      setState(() {
        _isVideoEnabled = !_isVideoEnabled;
      });

      // TODO: Implement with agora_rtc_rawdata
      // await widget.agoraEngine.muteLocalVideoStream(!_isVideoEnabled);
    } catch (e) {
      print('Error toggling video: $e');
    }
  }

  Future<void> _switchCamera() async {
    try {
      // Placeholder implementation for raw data
      print('Switching camera');

      widget.onSwitchCamera();

      // TODO: Implement with agora_rtc_rawdata
      // await widget.agoraEngine.switchCamera();
    } catch (e) {
      print('Error switching camera: $e');
    }
  }

  Future<void> _toggleSpeaker() async {
    try {
      // Placeholder implementation for raw data
      print('Toggling speaker: ${!_isSpeakerEnabled}');

      setState(() {
        _isSpeakerEnabled = !_isSpeakerEnabled;
      });

      // TODO: Implement with agora_rtc_rawdata
      // await widget.agoraEngine.setEnableSpeakerphone(!_isSpeakerEnabled);
    } catch (e) {
      print('Error toggling speaker: $e');
    }
  }

  void _toggleScreenShare() {
    setState(() {
      _isScreenSharing = !_isScreenSharing;
    });
    widget.onScreenShare?.call();
  }

  void _toggleRecording() {
    setState(() {
      _isRecording = !_isRecording;
    });
    widget.onRecordCall?.call();
  }
}

// Raw Data Specific Controls
class RawDataCallControls extends StatefulWidget {
  final dynamic rawDataProcessor;
  final VoidCallback onCallEnd;
  final VoidCallback onToggleAudioProcessing;
  final VoidCallback onToggleVideoProcessing;

  const RawDataCallControls({
    Key? key,
    required this.rawDataProcessor,
    required this.onCallEnd,
    required this.onToggleAudioProcessing,
    required this.onToggleVideoProcessing,
  }) : super(key: key);

  @override
  State<RawDataCallControls> createState() => _RawDataCallControlsState();
}

class _RawDataCallControlsState extends State<RawDataCallControls> {
  bool _isAudioProcessing = false;
  bool _isVideoProcessing = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.8),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Audio Processing Toggle
          _buildRawDataButton(
            icon: _isAudioProcessing ? Icons.audio_file : Icons.audiotrack,
            label: _isAudioProcessing ? 'Proc Audio' : 'Raw Audio',
            onPressed: _toggleAudioProcessing,
            isActive: _isAudioProcessing,
          ),

          // Video Processing Toggle
          _buildRawDataButton(
            icon: _isVideoProcessing ? Icons.video_file : Icons.videocam,
            label: _isVideoProcessing ? 'Proc Video' : 'Raw Video',
            onPressed: _toggleVideoProcessing,
            isActive: _isVideoProcessing,
          ),

          // End Call
          Container(
            width: 60,
            height: 60,
            decoration: const BoxDecoration(
              color: Colors.red,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(Icons.call_end, color: Colors.white, size: 30),
              onPressed: widget.onCallEnd,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRawDataButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    required bool isActive,
  }) {
    return Column(
      children: [
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: isActive ? Colors.green : Colors.blue,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: Icon(icon, color: Colors.white, size: 24),
            onPressed: onPressed,
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
      ],
    );
  }

  void _toggleAudioProcessing() {
    setState(() {
      _isAudioProcessing = !_isAudioProcessing;
    });
    widget.onToggleAudioProcessing();
  }

  void _toggleVideoProcessing() {
    setState(() {
      _isVideoProcessing = !_isVideoProcessing;
    });
    widget.onToggleVideoProcessing();
  }
}
