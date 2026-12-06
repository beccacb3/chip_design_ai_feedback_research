module tb_REQ_STEP_INDEX_UPDATE;

    // Parameters
    localparam MAX_STEP_INDEX = 88;
    localparam MIN_STEP_INDEX = 0;

    // DUT signals
    reg clock;
    reg reset;
    reg [3:0] inPCM;
    reg inValid;
    reg [15:0] inPredictSamp;
    reg [6:0] inStepIndex;
    reg inStateLoad;
    wire inReady;
    wire [15:0] outSamp;
    wire outValid;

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
        forever #5 clock = ~clock; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd0;
        inPCM = 4'd0;

        // Release reset
        #10 reset = 0;

        // Test step index underflow
        inStateLoad = 1;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd0; // Set to minimum
        #10 inStateLoad = 0; // Load initial state
        inValid = 1; // Assert valid input
        inPCM = 4'd0; // No change
        #10 inValid = 0; // Deassert valid input
        #10 if (dut.inStepIndex !== MIN_STEP_INDEX) 
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] step index underflow check failed");

        // Test step index normal update
        inStateLoad = 1;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd10; // Set to normal value
        #10 inStateLoad = 0; // Load initial state
        inValid = 1; // Assert valid input
        inPCM = 4'd1; // Simulate a valid PCM input that should increment step index
        #10 inValid = 0; // Deassert valid input
        #10 if (dut.inStepIndex !== 7'd11) 
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] step index normal update check failed");

        // Test step index overflow
        inStateLoad = 1;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd88; // Set to maximum
        #10 inStateLoad = 0; // Load initial state
        inValid = 1; // Assert valid input
        inPCM = 4'd1; // Simulate a valid PCM input that should increment step index
        #10 inValid = 0; // Deassert valid input
        #10 if (dut.inStepIndex !== MAX_STEP_INDEX) 
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] step index overflow check failed");

        // Final check to ensure no overflow occurred
        inStateLoad = 1;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'd89; // Attempt to set beyond max
        #10 inStateLoad = 0; // Load initial state
        inValid = 1; // Assert valid input
        inPCM = 4'd1; // Simulate a valid PCM input
        #10 inValid = 0; // Deassert valid input
        #10 if (dut.inStepIndex !== MAX_STEP_INDEX) 
            $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] step index overflow check failed");

        // If all checks pass
        $display("PASS: [REQ_STEP_INDEX_UPDATE]");
        $finish;
    end

endmodule
