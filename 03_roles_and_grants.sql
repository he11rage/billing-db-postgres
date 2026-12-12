CREATE ROLE billing_manager LOGIN PASSWORD 'CHANGE_ME';
CREATE ROLE billing_station LOGIN PASSWORD 'CHANGE_ME';
CREATE ROLE billing_mobile LOGIN PASSWORD 'CHANGE_ME';


REVOKE ALL ON SCHEMA billing_core FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA billing_core FROM PUBLIC;
REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA billing_api FROM PUBLIC;
REVOKE EXECUTE ON ALL PROCEDURES IN SCHEMA billing_api FROM PUBLIC;


GRANT USAGE ON SCHEMA billing_api
TO billing_manager, billing_station, billing_mobile;

GRANT SELECT ON billing_api.show_tariff TO billing_manager;
GRANT EXECUTE ON PROCEDURE billing_api.add_tariff TO billing_manager;
GRANT EXECUTE ON PROCEDURE billing_api.update_tariff TO billing_manager;
GRANT EXECUTE ON PROCEDURE billing_api.deactivate_tariff TO billing_manager;
GRANT EXECUTE ON PROCEDURE billing_api.charge_subscription_fee TO billing_manager;
GRANT EXECUTE ON PROCEDURE billing_api.add_subscriber TO billing_manager;
GRANT EXECUTE ON PROCEDURE billing_api.update_subscriber TO billing_manager;
GRANT EXECUTE ON FUNCTION billing_api.get_subscriber_info TO billing_manager;
GRANT EXECUTE ON PROCEDURE billing_api.deposit_balance TO billing_manager;
GRANT EXECUTE ON PROCEDURE billing_api.block_subscriber TO billing_manager;
GRANT EXECUTE ON PROCEDURE billing_api.unblock_subscriber TO billing_manager;

GRANT EXECUTE ON FUNCTION billing_api.get_user_minutes TO billing_station;
GRANT EXECUTE ON PROCEDURE billing_api.charge_completed_call TO billing_station;

GRANT EXECUTE ON FUNCTION billing_api.get_user_transactions TO billing_mobile;
GRANT EXECUTE ON PROCEDURE billing_api.transfer_money TO billing_mobile;