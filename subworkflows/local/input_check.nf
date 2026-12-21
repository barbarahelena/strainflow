//
// Check input samplesheet and get read channels
//

include { SAMPLESHEETCHECK } from '../../modules/local/samplesheetcheck'

workflow INPUT_CHECK {
    take:
    samplesheet // file: /path/to/samplesheet.csv

    main:

    SAMPLESHEETCHECK ( samplesheet )

    sambz = SAMPLESHEETCHECK.out.csv
        .splitCsv ( header:true, sep:',' )
        .map { row -> create_meta_channel(row) }

    emit:
    sambz
    samplesheet = SAMPLESHEETCHECK.out.csv
    versions = SAMPLESHEETCHECK.out.versions // channel: [ versions.yml ]
}

// Function to get list of [ meta, [ sambz ] ]
def create_meta_channel(Map row) {
    // Create meta map
    def meta = [:]
    meta.id = row.sampleID
    meta.subject = row.subjectID

    // Add path(s) of the sambz file to the meta map
    if (!file(row.sambz).exists()) {
        error("ERROR: Please check input samplesheet -> Sambz2 file does not exist!\n${row.sambz}")
    }
    return [meta, [file(row.sambz)]]
}
