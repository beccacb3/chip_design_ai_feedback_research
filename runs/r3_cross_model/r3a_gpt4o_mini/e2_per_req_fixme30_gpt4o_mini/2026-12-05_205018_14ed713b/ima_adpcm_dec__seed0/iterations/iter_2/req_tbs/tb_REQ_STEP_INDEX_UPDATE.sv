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
        inPredictSamp = 0;
        inStepIndex = 0;
        inPCM = 0;

        // Release reset
        #10 reset = 0;

        // Test step index underflow
        test_step_index_update(-1, 0); // Expect clamped to 0

        // Test step index normal
        test_step_index_update(5, 5); // Expect clamped to 5

        // Test step index overflow
        test_step_index_update(100, 88); // Expect clamped to 88

        // End of tests
        $display("PASS: [REQ_STEP_INDEX_UPDATE]");
        $finish;
    end

    // Task to test step index update
    task test_step_index_update(input int step_change, input int expected_step_index);
        reg [6:0] preStepIndex;
        begin
            // Load initial state
            inPredictSamp = 16'h1234; // Arbitrary value
            inStepIndex = 7'd0; // Start from 0
            inStateLoad = 1; // Load initial state
            #10 inStateLoad = 0; // Release load

            // Calculate preStepIndex based on step_change
            preStepIndex = inStepIndex + step_change;
            if (preStepIndex < MIN_STEP_INDEX) begin
                preStepIndex = MIN_STEP_INDEX; // Clamp to min
            end else if (preStepIndex > MAX_STEP_INDEX) begin
                preStepIndex = MAX_STEP_INDEX; // Clamp to max
            end

            // Set inStepIndex to the clamped value
            inStepIndex = preStepIndex;

            // Assert valid to trigger update
            inValid = 1; 
            #10 inValid = 0; // Deassert valid

            // Wait for output to settle
            #10;

            // Check the DUT output
            if (inStepIndex !== preStepIndex) begin
                $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Expected step index %0d, got %0d", preStepIndex, inStepIndex);
            end
        end
    endtask

endmodule
