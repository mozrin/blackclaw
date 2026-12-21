#ifndef BLACKCLAW_CENSUS_HPP
#define BLACKCLAW_CENSUS_HPP

#include <memory>
#include <optional>
#include <stdexcept>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

#include <blackclaw/census.h>

namespace blackclaw {

class census_error : public std::runtime_error {
public:
    explicit census_error(bc_status status, long http_status = 0, std::string_view body = {})
        : std::runtime_error("Census read failed (status " + std::to_string(status) + ")"),
          status(status), http_status(http_status), response_body(body) {}

    const bc_status status;
    const long http_status;
    const std::string response_body;
};

class census_result {
public:
    explicit census_result(bc_result raw) noexcept : value_(raw) {}
    ~census_result() { bc_result_free(&value_); }

    census_result(const census_result&) = delete;
    census_result& operator=(const census_result&) = delete;

    census_result(census_result&& other) noexcept : value_(std::exchange(other.value_, {})) {}

    bc_status status() const noexcept { return value_.status; }

    std::string_view body() const noexcept {
        return value_.body
            ? std::string_view(reinterpret_cast<const char*>(value_.body), value_.body_size)
            : std::string_view{};
    }

    const json_t* document() const {
        if (value_.status != BC_OK) {
            throw census_error(value_.status, value_.http_status, body());
        }
        return value_.document;
    }

private:
    bc_result value_;
};

class census_character {
public:
    explicit census_character(bc_character* value) : value_(value, bc_character_free) {}

    std::string_view id() const { return bc_character_id(value_.get()); }

    std::optional<std::string_view> name() const {
        const char* name = bc_character_name(value_.get());
        if (name) {
            return name;
        }
        return std::nullopt;
    }

    std::optional<long long> level() const {
        long long level;
        if (bc_character_level(value_.get(), &level)) {
            return level;
        }
        return std::nullopt;
    }

    const json_t* raw() const { return bc_character_raw(value_.get()); }

private:
    std::unique_ptr<bc_character, decltype(&bc_character_free)> value_;
};

class census_tournament {
public:
    explicit census_tournament(bc_tournament* value) : value_(value, bc_tournament_free) {}

    std::string_view id() const { return bc_tournament_id(value_.get()); }

    std::optional<std::string_view> description() const {
        const char* description = bc_tournament_description(value_.get());
        if (description) {
            return description;
        }
        return std::nullopt;
    }

    const json_t* raw() const { return bc_tournament_raw(value_.get()); }

private:
    std::unique_ptr<bc_tournament, decltype(&bc_tournament_free)> value_;
};

class census_client {
public:
    using query_parameters = std::vector<std::pair<std::string, std::string>>;

    explicit census_client(const std::string& service_id, const char* base_url = nullptr)
        : client_(make_client(service_id, base_url), bc_client_free) {}

    census_result discover(const std::string& ns) const {
        return census_result(bc_discover(client_.get(), ns.c_str()));
    }

    census_result query(const std::string& ns, const std::string& collection,
        const query_parameters& filters = {}) const {
        const auto values = parameters(filters);
        return census_result(bc_query(client_.get(), ns.c_str(), collection.c_str(), values.data(), values.size()));
    }

    census_result lookup(const std::string& ns, const std::string& collection,
        const std::string& id, const query_parameters& filters = {}) const {
        const auto values = parameters(filters);
        return census_result(bc_lookup(client_.get(), ns.c_str(), collection.c_str(), id.c_str(), values.data(), values.size()));
    }

    std::optional<json_int_t> count(const std::string& ns, const std::string& collection,
        const query_parameters& filters = {}) const {
        const auto values = parameters(filters);
        const census_result result(bc_count(client_.get(), ns.c_str(), collection.c_str(), values.data(), values.size()));
        if (result.status() == BC_UNSUPPORTED) {
            return std::nullopt;
        }
        return json_integer_value(json_object_get(result.document(), "count"));
    }

    census_result discover_xml(const std::string& ns) const {
        return census_result(bc_discover_xml(client_.get(), ns.c_str()));
    }

    census_result collection_xml(const std::string& ns, const std::string& collection,
        bool count_records = false, const query_parameters& filters = {}) const {
        const auto values = parameters(filters);
        return census_result(bc_collection_xml(
            client_.get(), ns.c_str(), collection.c_str(), count_records, values.data(), values.size()));
    }

    census_result lookup_xml(const std::string& ns, const std::string& collection, const std::string& id,
        const query_parameters& filters = {}) const {
        const auto values = parameters(filters);
        return census_result(bc_lookup_xml(
            client_.get(), ns.c_str(), collection.c_str(), id.c_str(), values.data(), values.size()));
    }

    census_result image(const std::string& product, const std::string& directory, const std::string& filename) const {
        return census_result(bc_image(client_.get(), product.c_str(), directory.c_str(), filename.c_str()));
    }

    std::optional<census_character> character(const std::string& ns, const std::string& id) const {
        bc_character* value = nullptr;
        const auto status = bc_character_lookup(client_.get(), ns.c_str(), id.c_str(), &value);
        if (status == BC_NOT_FOUND) {
            return std::nullopt;
        }
        if (status != BC_OK) {
            throw census_error(status);
        }
        return census_character(value);
    }

    std::optional<census_tournament> tournament(const std::string& id) const {
        bc_tournament* value = nullptr;
        const auto status = bc_tournament_lookup(client_.get(), id.c_str(), &value);
        if (status == BC_NOT_FOUND) {
            return std::nullopt;
        }
        if (status != BC_OK) {
            throw census_error(status);
        }
        return census_tournament(value);
    }

private:
    struct runtime {
        runtime() {
            if (bc_initialize() != BC_OK) {
                throw census_error(BC_TRANSPORT_ERROR);
            }
        }
        ~runtime() { bc_cleanup(); }
    };

    static bc_client* make_client(const std::string& service_id, const char* base_url) {
        static const runtime curl_runtime;
        auto* client = bc_client_create(service_id.c_str(), base_url);
        if (!client) {
            throw census_error(BC_INVALID_REQUEST);
        }
        return client;
    }

    static std::vector<bc_query_parameter> parameters(const query_parameters& query) {
        std::vector<bc_query_parameter> values;
        values.reserve(query.size());
        for (const auto& item : query) {
            values.push_back({item.first.c_str(), item.second.c_str()});
        }
        return values;
    }

    std::unique_ptr<bc_client, decltype(&bc_client_free)> client_;
};

class eq2_client {
public:
    explicit eq2_client(const std::string& service_id, const char* base_url = nullptr)
        : census_(service_id, base_url) {}

    std::optional<census_character> character(const std::string& id) const {
        return census_.character(BC_NAMESPACE_EQ2, id);
    }

private:
    census_client census_;
};

class event_subscription {
public:
    event_subscription(const std::string& service_id, const bc_event_filter& filter) {
        const auto status = bc_event_subscription_create(service_id.c_str(), &filter, &value_);
        if (status != BC_OK) {
            throw census_error(status);
        }
    }

    ~event_subscription() { bc_event_subscription_free(&value_); }

    event_subscription(const event_subscription&) = delete;
    event_subscription& operator=(const event_subscription&) = delete;

    std::string_view url() const { return value_.url; }
    std::string_view message() const { return value_.message; }

    static census_result decode(std::string_view frame) {
        return census_result(bc_event_decode(frame.data(), frame.size()));
    }

private:
    bc_event_subscription value_{};
};

} // namespace blackclaw

#endif
