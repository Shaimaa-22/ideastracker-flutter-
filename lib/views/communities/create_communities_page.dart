import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../view_models/community_view_model.dart';
import '../../utils/app_theme.dart';
import 'package:fluttertoast/fluttertoast.dart';

class CreateCommunityPage extends StatefulWidget {
  const CreateCommunityPage({super.key});

  @override
  State<CreateCommunityPage> createState() => _CreateCommunityPageState();
}

class _CreateCommunityPageState extends State<CreateCommunityPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  String _communityType = 'public';
  bool _isLoading = false;

  Future<void> _createCommunity() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final communityViewModel =
        Provider.of<CommunityViewModel>(context, listen: false);
    final success = await communityViewModel.createCommunity(
      _nameController.text.trim(),
      _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      _communityType,
    );

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
      Fluttertoast.showToast(
        msg: communityViewModel.message,
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: success ? Colors.green : Colors.red,
        textColor: Colors.white,
        fontSize: 16.0,
      );
      if (success) {
        Navigator.pop(context);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create New Community'),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.spacingLg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Start a new space for ideas!',
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppTheme.spacingLg),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Community Name',
                    hintText: 'e.g., "AI Innovators", "Startup Ideas"',
                    prefixIcon: Icon(Icons.groups),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Community name cannot be empty';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppTheme.spacingMd),
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Description (Optional)',
                    hintText: 'Briefly describe your community\'s purpose',
                    prefixIcon: Icon(Icons.description),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: AppTheme.spacingLg),
                Text(
                  'Community Type:',
                  style: theme.textTheme.titleMedium,
                ),
                RadioListTile<String>(
                  title: const Text('Public'),
                  subtitle: const Text('Anyone can join and see ideas.'),
                  value: 'public',
                  groupValue: _communityType,
                  onChanged: (value) {
                    setState(() {
                      _communityType = value!;
                    });
                  },
                ),
                RadioListTile<String>(
                  title: const Text('Private'),
                  subtitle: const Text('Members need approval to join.'),
                  value: 'private',
                  groupValue: _communityType,
                  onChanged: (value) {
                    setState(() {
                      _communityType = value!;
                    });
                  },
                ),
                const SizedBox(height: AppTheme.spacingXl),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _createCommunity,
                  icon: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.add_circle_outline),
                  label: Text(
                    _isLoading ? 'Creating...' : 'Create Community',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        vertical: AppTheme.spacingMd),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
