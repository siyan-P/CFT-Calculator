import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/constants/app_colors.dart';
import '../bloc/entry_bloc.dart';

class EntryScreen extends StatelessWidget {
  const EntryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => EntryBloc(),
      child: const _EntryScreenView(),
    );
  }
}

class _EntryScreenView extends StatefulWidget {
  const _EntryScreenView();

  @override
  State<_EntryScreenView> createState() => _EntryScreenViewState();
}

class _EntryScreenViewState extends State<_EntryScreenView> {
  final _formKey = GlobalKey<FormState>();
  final _circumferenceController = TextEditingController();
  final _lengthController = TextEditingController();

  @override
  void dispose() {
    _circumferenceController.dispose();
    _lengthController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Timber Entry'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Hoppus Log Dimensions',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _circumferenceController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Width / Circumference (inches)',
                            hintText: 'e.g. 40',
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter circumference';
                            }
                            if (double.tryParse(value) == null || double.parse(value) <= 0) {
                              return 'Must be greater than 0';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _lengthController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Length (feet)',
                            hintText: 'e.g. 10',
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter length';
                            }
                            if (double.tryParse(value) == null || double.parse(value) <= 0) {
                              return 'Must be greater than 0';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      // Trigger Bloc Event to calculate and add entry
                    }
                  },
                  child: const Text('Calculate & Add to Session'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
