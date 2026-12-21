"""Normalize generated public Census requests and their JSON mappings."""

import json
from pathlib import Path


def replace_generated_code(path: Path, original: str, replacement: str, count: int) -> None:
    """Apply a known generator correction and fail if its template changes."""
    source = path.read_text(encoding="utf-8")
    if source.count(original) != count:
        raise ValueError(f"Unexpected generator output in {path.name}: {original}")
    path.write_text(source.replace(original, replacement), encoding="utf-8")


def fix_public_wire(staging: Path) -> None:
    """Serialize exploded Census options and retain nested JSON values."""
    dart_api = staging / "dart-dio/lib/src/api/public_census_api.dart"
    replace_generated_code(dart_api, "if (query != null) r'query': query,", "...?query,", 3)
    replace_generated_code(dart_api, "Map<String, String>? query,", "Map<String, Object?>? query,", 3)
    replace_generated_code(
        staging / "dart-dio/pubspec.yaml",
        "  dio: '^5.7.0'",
        "  dio: '^5.7.0'\n  json_bigint: 3.1.0",
        1,
    )
    replace_generated_code(
        dart_api, "      method: r'GET',", "      method: r'GET',\n      responseType: ResponseType.plain,",
        4,
    )
    replace_generated_code(dart_api, "await _dio.request<Object>(", "await _dio.request<String>(", 4)
    dart_index = staging / "dart-dio/lib/blackclaw_census.dart"
    dart_index.write_text(
        dart_index.read_text(encoding="utf-8")
        + "\nexport 'src/read/census_client.dart';\nexport 'src/read/event_subscription.dart';\n",
        encoding="utf-8",
    )
    replace_generated_code(
        dart_api,
        "deserialize<Map<String, Object>, Object>(rawData, 'Map<String, Object>', growable: true)",
        "Map<String, Object?>.from(decodeJson(rawData) as Map)",
        4,
    )
    replace_generated_code(dart_api, "Map<String, Object>", "Map<String, Object?>", 16)
    for parameter, occurrences in (
        ("serviceId", 4), ("namespace", 4), ("collection", 3), ("identifier", 1),
    ):
        replace_generated_code(
            dart_api, f"{parameter}.toString()", f"Uri.encodeComponent({parameter})", occurrences,
        )
    dart_assets = dart_api.with_name("census_assets_api.dart")
    replace_generated_code(
        dart_api, "import 'package:blackclaw_census/src/deserialize.dart';\n",
        "import 'package:json_bigint/json_bigint.dart';\n", 1,
    )
    replace_generated_code(dart_assets, "import 'package:blackclaw_census/src/deserialize.dart';\n", "", 1)
    for parameter in ("product", "imageDirectory", "filename"):
        replace_generated_code(
            dart_assets, f"{parameter}.toString()", f"Uri.encodeComponent({parameter})", 1,
        )

    fix_python_query(staging / "python/blackclaw_census/api/public_census_api.py", 3)
    rust_api = staging / "rust/src/apis/public_census_api.rs"
    replace_generated_code(
        rust_api,
        'req_builder.query(&[("query", &serde_json::to_string(param_value)?)])',
        "req_builder.query(param_value)",
        3,
    )
    replace_generated_code(
        rust_api, "Option<std::collections::HashMap<String, String>>", "Option<&[(&str, &str)]>", 3,
    )
    rust_lib = staging / "rust/src/lib.rs"
    rust_lib.write_text(rust_lib.read_text(encoding="utf-8") + "\npub mod read;\n", encoding="utf-8")

    go_api = staging / "go/api_public_census.go"
    replace_generated_code(
        go_api,
        'parameterAddToHeaderOrQuery(localVarQueryParams, "query", r.query, "form", "")',
        "for name, value := range *r.query {\n\t\t\tlocalVarQueryParams.Set(name, value)\n\t\t}",
        3,
    )
    replace_generated_code(
        go_api, "\tquery *map[string]string", "\tquery *map[string]string\n\tqueryPairs url.Values", 3,
    )
    for operation in ("CountCollection", "LookupRecord", "QueryCollection"):
        receiver = f"Api{operation}Request"
        marker = f"func (r {receiver}) Execute()"
        replace_generated_code(
            go_api, marker,
            "// QueryPairs adds query parameters, including repeated field filters.\n"
            f"func (r {receiver}) QueryPairs(query url.Values) {receiver} {{\n"
            "\tr.queryPairs = query\n\treturn r\n}\n\n" + marker,
            1,
        )
    replace_generated_code(
        go_api,
        "\t\t\tlocalVarQueryParams.Set(name, value)\n\t\t}\n\t}",
        "\t\t\tlocalVarQueryParams.Set(name, value)\n\t\t}\n\t}\n"
        "\tfor name, values := range r.queryPairs {\n"
        "\t\tfor _, value := range values {\n\t\t\tlocalVarQueryParams.Add(name, value)\n\t\t}\n\t}",
        3,
    )
    replace_generated_code(go_api, '\t"context"\n', '\t"context"\n\t"encoding/json"\n', 1)
    replace_generated_code(
        go_api,
        'err = a.client.decode(&localVarReturnValue, localVarBody, localVarHTTPResponse.Header.Get("Content-Type"))',
        "decoder := json.NewDecoder(bytes.NewReader(localVarBody))\n"
        "\tdecoder.UseNumber()\n"
        "\terr = decoder.Decode(&localVarReturnValue)\n"
        "\tif err == nil && len(bytes.TrimSpace(localVarBody[decoder.InputOffset():])) != 0 {\n"
        '\t\terr = reportError("unexpected data after Census JSON document")\n'
        "\t}",
        4,
    )

    kotlin_api = (
        staging / "kotlin/src/main/kotlin/io/github/mozrin/blackclaw/census/apis/PublicCensusApi.kt"
    )
    replace_generated_code(
        kotlin_api,
        'put("query", toMultiValue(query.toList(), ""))',
        "putAll(query)",
        3,
    )
    replace_generated_code(
        kotlin_api,
        "query: kotlin.collections.Map<kotlin.String, kotlin.String>?",
        "query: kotlin.collections.Map<kotlin.String, kotlin.collections.List<kotlin.String>>?",
        9,
    )
    replace_generated_code(
        kotlin_api, "kotlin.collections.Map<kotlin.String, kotlin.Any>", "com.google.gson.JsonObject", 24,
    )
    build_gradle = staging / "kotlin/build.gradle"
    replace_generated_code(build_gradle, "apply plugin: 'kotlin'\n", "apply plugin: 'kotlin'\napply plugin: 'java-library'\n", 1)
    replace_generated_code(build_gradle, 'implementation "com.google.code.gson:gson:', 'api "com.google.code.gson:gson:', 1)
    replace_generated_code(build_gradle, 'implementation "com.squareup.okhttp3:okhttp:', 'api "com.squareup.okhttp3:okhttp:', 1)

    swift_api = staging / "swift/Sources/BlackclawCensus/APIs/PublicCensusAPI.swift"
    replace_generated_code(
        swift_api,
        "        var localVariableUrlComponents = URLComponents(string: localVariableURLString)\n"
        "        localVariableUrlComponents?.queryItems = APIHelper.mapValuesToQueryItems([\n"
        '            "query": (wrappedValue: query?.asParameter(codableHelper: apiConfiguration.codableHelper), isExplode: true),\n'
        "        ])",
        "        var localVariableUrlComponents = URLComponents(string: localVariableURLString)\n"
        "        if let query {\n"
        "            localVariableUrlComponents?.queryItems = query\n"
        "                .map { URLQueryItem(name: $0.key, value: $0.value) }\n"
        "        }\n"
        "        if let encodedQuery = localVariableUrlComponents?.percentEncodedQuery {\n"
        '            localVariableUrlComponents?.percentEncodedQuery = encodedQuery.replacingOccurrences(of: "+", with: "%2B")\n'
        "        }",
        3,
    )
    replace_generated_code(
        swift_api, "query: [String: String]?", "query: [(key: String, value: String)]?", 6,
    )

    php_api = staging / "php/lib/Api/PublicCensusApi.php"
    replace_generated_code(
        php_api, "JSON_THROW_ON_ERROR);", "JSON_THROW_ON_ERROR | JSON_BIGINT_AS_STRING);", 1,
    )
    fix_typescript_wire(staging / "typescript-axios")


def fix_typescript_wire(package: Path) -> None:
    """Use lossless JSON and explicit response types for the new Axios APIs."""
    manifest_path = package / "package.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    manifest["dependencies"]["lossless-json"] = "4.3.4"
    manifest_path.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")

    api = package / "api.ts"
    source = api.read_text(encoding="utf-8")
    legacy, asset_marker, assets_and_xml = source.partition("export const CensusAssetsApiAxiosParamCreator")
    assets, xml_marker, xml_and_public = assets_and_xml.partition("export const CensusXMLApiAxiosParamCreator")
    xml, public_marker, public = xml_and_public.partition("export const PublicCensusApiAxiosParamCreator")
    request = "const localVarRequestOptions = { method: 'GET', ...baseOptions, ...options};"
    if tuple(section.count(request) for section in (assets, xml, public)) != (1, 3, 4):
        raise ValueError("Unexpected Axios public Census generator output")
    legacy = "import { isSafeNumber, LosslessNumber, parse } from 'lossless-json';\n" + legacy
    assets = assets.replace(request, request.replace("...baseOptions", "responseType: 'arraybuffer' as const, ...baseOptions"))
    assets = assets.replace("AxiosPromise<File>", "AxiosPromise<ArrayBuffer | Uint8Array>")
    xml = xml.replace(request, request.replace("...baseOptions", "responseType: 'text' as const, ...baseOptions"))
    public = public.replace(
        request,
        "const localVarRequestOptions = {\n"
        "                method: 'GET',\n"
        "                responseType: 'text' as const,\n"
        "                transformResponse: [(data: unknown) => typeof data === 'string' && data.length > 0\n"
        "                    ? parse(data, undefined, value => isSafeNumber(value) ? Number(value) : new LosslessNumber(value))\n"
        "                    : data],\n"
        "                ...baseOptions,\n"
        "                ...options,\n"
        "            };",
    )
    api.write_text(legacy + asset_marker + assets + xml_marker + xml + public_marker + public, encoding="utf-8")
    index = package / "index.ts"
    index.write_text(index.read_text(encoding="utf-8") + '\nexport * from "./read";\n', encoding="utf-8")


def fix_python_query(api: Path, operations: int) -> None:
    """Accept ordered filter pairs as well as mappings in the Python client."""
    replace_generated_code(
        api,
        "query: Annotated[Optional[Dict[str, StrictStr]],",
        "query: Annotated[Optional[Union[Dict[str, StrictStr], List[Tuple[StrictStr, StrictStr]]]],",
        operations * 3,
    )
    replace_generated_code(
        api,
        "_query_params.append(('query', query))",
        "_query_params.extend(query.items() if isinstance(query, dict) else query)",
        operations,
    )


def fix_xml_wire(staging: Path) -> None:
    """Send exploded filters and decode XML as text instead of a JSON string."""
    dart_api = staging / "dart-dio/lib/src/api/census_xml_api.dart"
    replace_generated_code(dart_api, "if (query != null) r'query': query,", "...?query,", 2)
    for parameter, occurrences in (
        ("serviceId", 3), ("namespace", 3), ("collection", 2), ("identifier", 1),
    ):
        replace_generated_code(
            dart_api, f"{parameter}.toString()", f"Uri.encodeComponent({parameter})", occurrences,
        )
    fix_python_query(staging / "python/blackclaw_census/api/census_xml_api.py", 2)
    for target, relative, original, replacement in (
        ("go", "api_census_xml.go",
         'parameterAddToHeaderOrQuery(localVarQueryParams, "query", r.query, "form", "")',
         "for name, value := range *r.query {\n\t\t\tlocalVarQueryParams.Set(name, value)\n\t\t}"),
        ("rust", "src/apis/census_xml_api.rs",
         'req_builder.query(&[("query", &serde_json::to_string(param_value)?)])',
         "req_builder.query(param_value)"),
        ("kotlin", "src/main/kotlin/io/github/mozrin/blackclaw/census/apis/CensusXMLApi.kt",
         'put("query", toMultiValue(query.toList(), ""))',
         "query.forEach { (name, value) -> put(name, listOf(value)) }"),
        ("swift", "Sources/BlackclawCensus/APIs/CensusXMLAPI.swift",
         "        localVariableUrlComponents?.queryItems = APIHelper.mapValuesToQueryItems([\n"
         '            "query": (wrappedValue: query?.asParameter(codableHelper: apiConfiguration.codableHelper), isExplode: true),\n'
         "        ])",
         "        if let query {\n"
         "            localVariableUrlComponents?.queryItems = query.sorted { $0.key < $1.key }\n"
         "                .map { URLQueryItem(name: $0.key, value: $0.value) }\n"
         "        }\n"
         "        if let encodedQuery = localVariableUrlComponents?.percentEncodedQuery {\n"
         '            localVariableUrlComponents?.percentEncodedQuery = encodedQuery.replacingOccurrences(of: "+", with: "%2B")\n'
         "        }"),
    ):
        replace_generated_code(staging / target / relative, original, replacement, 2)

    rust_api = staging / "rust/src/apis/census_xml_api.rs"
    replace_generated_code(rust_api, ", ContentType", "", 1)
    replace_generated_code(
        rust_api,
        '    let content_type = resp\n'
        '        .headers()\n'
        '        .get("content-type")\n'
        '        .and_then(|v| v.to_str().ok())\n'
        '        .unwrap_or("application/octet-stream");\n'
        '    let content_type = super::ContentType::from(content_type);\n',
        "",
        3,
    )
    replace_generated_code(
        rust_api,
        '        let content = resp.text().await?;\n'
        '        match content_type {\n'
        '            ContentType::Json => serde_json::from_str(&content).map_err(Error::from),\n'
        '            ContentType::Text => return Err(Error::from(serde_json::Error::custom("Received `text/plain` content type response that cannot be converted to `String`"))),\n'
        '            ContentType::Unsupported(unknown_type) => return Err(Error::from(serde_json::Error::custom(format!("Received `{unknown_type}` content type response that cannot be converted to `String`")))),\n'
        '        }',
        '        Ok(resp.text().await?)',
        3,
    )

    replace_generated_code(
        staging / "kotlin/src/main/kotlin/io/github/mozrin/blackclaw/census/infrastructure/ApiClient.kt",
        "            mediaType == TEXT_MEDIA_TYPE -> body.string() as? T",
        '            mediaType in listOf(TEXT_MEDIA_TYPE, XML_MEDIA_TYPE, "text/xml") -> body.string() as? T',
        1,
    )
    replace_generated_code(
        staging / "swift/Sources/BlackclawCensus/Infrastructure/URLSessionImplementations.swift",
        "        case is Data.Type:\n",
        '        case is String.Type where ["application/xml", "text/xml"].contains(httpResponse.mimeType ?? ""):\n'
        '            let result = String(decoding: data ?? Data(), as: UTF8.self) as! T\n'
        '            apiConfiguration.interceptor.didComplete(urlRequest: urlRequest, urlSession: urlSession, requestBuilder: self, data: data, response: httpResponse, result: .success(result))\n'
        '            completion(.success(Response(response: httpResponse, body: result, bodyData: data)))\n\n'
        "        case is Data.Type:\n",
        1,
    )
