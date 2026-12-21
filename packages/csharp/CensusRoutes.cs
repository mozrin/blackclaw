// Generated from openapi/census.yaml.
namespace Blackclaw.Census;

internal static class CensusRoutes
{
    public const string DiscoverCollections = "/s:{serviceId}/json/get/{namespace}/";
    public const string QueryCollection = "/s:{serviceId}/json/get/{namespace}/{collection}/";
    public const string LookupRecord = "/s:{serviceId}/json/get/{namespace}/{collection}/{identifier}";
    public const string CountCollection = "/s:{serviceId}/json/count/{namespace}/{collection}/";
    public const string DiscoverCollectionsXml = "/s:{serviceId}/xml/get/{namespace}/";
    public const string ReadCollectionXml = "/s:{serviceId}/xml/{verb}/{namespace}/{collection}/";
    public const string LookupRecordXml = "/s:{serviceId}/xml/get/{namespace}/{collection}/{identifier}";
    public const string GetImageFile = "/files/{product}/images/{imageDirectory}/{filename}";
}
