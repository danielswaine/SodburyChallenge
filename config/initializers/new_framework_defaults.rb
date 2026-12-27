# Be sure to restart your server when you modify this file.

Rails.application.config.action_controller.raise_on_unfiltered_parameters = true

Rails.application.config.action_controller.per_form_csrf_tokens = true

Rails.application.config.action_controller.forgery_protection_origin_check = true

ActiveSupport.to_time_preserves_timezone = true

Rails.application.config.active_record.belongs_to_required_by_default = true

ActiveSupport.halt_callback_chains_on_return_false = false
