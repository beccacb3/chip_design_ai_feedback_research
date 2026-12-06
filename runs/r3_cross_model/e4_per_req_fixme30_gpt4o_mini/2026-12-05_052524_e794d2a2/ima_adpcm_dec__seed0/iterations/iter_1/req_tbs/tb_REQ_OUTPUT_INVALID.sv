module tb_REQ_OUTPUT_INVALID;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg         reset;
    reg         clock;
    reg [3:0]   inPCM;
    reg         inValid;
    reg [15:0]  inPredictSamp;
    reg [6:0]   inStepIndex;
    reg         inStateLoad;
    wire        inReady;
    wire [15:0] outSamp;
    wire        outValid;

    // Instantiate the DUT
    ima_adpcm_dec dut (
        .clock(clock),
        .reset(reset),
        .inPCM(inPCM),
        .inValid(inValid),
        .inReady(inReady),
        .inPredictSamp(inPredictSamp),
        .inStepIndex(inStepIndex),
        .inStateLoad(inStateLoad),
        .outSamp(outSamp),
        .outValid(outValid)
    );

    // Clock generation
    initial begin
        clock = 0;
        forever #(CLK_PERIOD / 2) clock = ~clock;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        inPCM = 4'b0000;
        inValid = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'b0000000;
        inStateLoad = 0;

        // Release reset
        #(CLK_PERIOD) reset = 0;

        // Test case: No predictor valid, no output
        // Ensure outValid is low when predictor is not valid
        inValid = 1; // Set inValid to process input
        inStateLoad = 1; // Load initial state
        inPredictSamp = 16'h1234; // Example initial predictor
        inStepIndex = 7'b0000001; // Example initial step index

        // Wait for a clock cycle to process the input
        #(CLK_PERIOD);
        inStateLoad = 0; // Clear state load signal

        // Check output validity
        if (outValid) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] Expected outValid to be low when predictor is not valid.");
        end

        // Now simulate the condition where predictor is not valid
        inValid = 0; // Clear inValid to simulate no valid input
        #(CLK_PERIOD); // Wait for a clock cycle

        // Check that outValid remains low
        if (outValid) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] Expected outValid to remain low after clearing inValid.");
        end

        // End of test
        $display("PASS: [REQ_OUTPUT_INVALID]");
        $finish;
    end

endmodule
