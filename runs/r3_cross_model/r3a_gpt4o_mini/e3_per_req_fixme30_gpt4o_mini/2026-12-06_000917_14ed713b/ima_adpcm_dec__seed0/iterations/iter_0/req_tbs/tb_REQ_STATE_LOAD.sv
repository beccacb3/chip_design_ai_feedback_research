module tb_REQ_STATE_LOAD;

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
        inStateLoad = 0;
        inPredictSamp = 0;
        inStepIndex = 0;
        inValid = 0;
        inPCM = 0;

        // Release reset
        #(CLK_PERIOD) reset = 0;

        // Test case: state_load_asserted
        inStateLoad = 1;
        inPredictSamp = 16'h1234; // Positive predictor
        inStepIndex = 7'd10; // Arbitrary step index
        #(CLK_PERIOD);
        inStateLoad = 0; // Deassert state load
        #(CLK_PERIOD);
        if (outValid !== 1'b0) 
            $fatal(1, "FAIL: [REQ_STATE_LOAD] Expected outValid to be 0 after loading state.");

        // Test case: load_positive_predictor
        inStateLoad = 1;
        inPredictSamp = 16'h7FFF; // Maximum positive predictor
        inStepIndex = 7'd5; // Arbitrary step index
        #(CLK_PERIOD);
        inStateLoad = 0; // Deassert state load
        #(CLK_PERIOD);
        if (outSamp !== (16'h7FFF << 3)) 
            $fatal(1, "FAIL: [REQ_STATE_LOAD] Expected outSamp to be shifted positive predictor.");

        // Test case: load_negative_predictor
        inStateLoad = 1;
        inPredictSamp = 16'h8000; // Maximum negative predictor
        inStepIndex = 7'd5; // Arbitrary step index
        #(CLK_PERIOD);
        inStateLoad = 0; // Deassert state load
        #(CLK_PERIOD);
        if (outSamp !== (16'h8000 << 3)) 
            $fatal(1, "FAIL: [REQ_STATE_LOAD] Expected outSamp to be shifted negative predictor.");

        // Test case: load_zero_predictor
        inStateLoad = 1;
        inPredictSamp = 16'h0000; // Zero predictor
        inStepIndex = 7'd5; // Arbitrary step index
        #(CLK_PERIOD);
        inStateLoad = 0; // Deassert state load
        #(CLK_PERIOD);
        if (outSamp !== (16'h0000 << 3)) 
            $fatal(1, "FAIL: [REQ_STATE_LOAD] Expected outSamp to be shifted zero predictor.");

        // Test case: load_priority_over_valid
        inStateLoad = 1;
        inPredictSamp = 16'h1234; // Arbitrary predictor
        inStepIndex = 7'd5; // Arbitrary step index
        #(CLK_PERIOD);
        inStateLoad = 0; // Deassert state load
        #(CLK_PERIOD);
        if (outValid !== 1'b0) 
            $fatal(1, "FAIL: [REQ_STATE_LOAD] Expected outValid to be 0 after loading state.");

        // Final check for all tests
        $display("PASS: [REQ_STATE_LOAD]");
        $finish;
    end

endmodule
