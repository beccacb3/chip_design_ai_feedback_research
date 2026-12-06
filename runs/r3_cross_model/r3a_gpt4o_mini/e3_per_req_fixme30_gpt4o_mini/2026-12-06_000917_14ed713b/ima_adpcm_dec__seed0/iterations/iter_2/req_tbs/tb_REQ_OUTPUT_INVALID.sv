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

        // Test case: No predictor valid, check output valid
        // Scenario: No predictor, no output
        inValid = 1; // Set inValid to indicate input is valid
        inPCM = 4'b0001; // Provide a sample input
        inStateLoad = 0; // Do not load initial state

        // Wait for a clock cycle to sample outputs
        #(CLK_PERIOD);
        
        // Check if outValid is cleared when predictor is not valid
        if (outValid) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be cleared when predictor is not valid.");
        end

        // Reset and check again
        reset = 1; // Assert reset
        #(CLK_PERIOD) reset = 0; // Release reset

        // Wait for a clock cycle to sample outputs
        #(CLK_PERIOD);
        
        // Check if outValid is cleared after reset
        if (outValid) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_INVALID] outValid should be cleared after reset.");
        end

        // End of test
        $display("PASS: [REQ_OUTPUT_INVALID]");
        $finish;
    end

endmodule
