module tb_REQ_STEP_INDEX_UPDATE;

    // Parameters
    localparam STEP_INDEX_MIN = 0;
    localparam STEP_INDEX_MAX = 88;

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
        .inPredictSamp(inPredictSamp),
        .inStepIndex(inStepIndex),
        .inStateLoad(inStateLoad),
        .inReady(inReady),
        .outSamp(outSamp),
        .outValid(outValid)
    );

    // Clock generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock; // 10 time units period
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
        test_step_index_update(-1, 0); // Expect clamped to 0

        // Test step index normal update
        test_step_index_update(5, 5); // Expect clamped to 5

        // Test step index overflow
        test_step_index_update(100, 88); // Expect clamped to 88

        // End of tests
        $display("PASS: [REQ_STEP_INDEX_UPDATE]");
        $finish;
    end

    // Task to test step index updates
    task test_step_index_update(input int step_change, input int expected_step_index);
        begin
            // Load initial state
            inPredictSamp = 16'h1234; // Arbitrary value
            inStepIndex = 7'd50; // Arbitrary initial step index
            inStateLoad = 1; // Load initial state
            #10 inStateLoad = 0; // Release load

            // Apply inValid and inPCM
            inValid = 1;
            inPCM = (step_change < 0) ? 4'd0 : (step_change > 15) ? 4'd15 : step_change[3:0]; // Clamp to 4-bit range
            #10; // Wait for one clock cycle

            // Update expected step index based on the change
            int new_step_index = inStepIndex + step_change;
            if (new_step_index < STEP_INDEX_MIN) begin
                new_step_index = STEP_INDEX_MIN;
            end else if (new_step_index > STEP_INDEX_MAX) begin
                new_step_index = STEP_INDEX_MAX;
            end

            // Check the step index
            if (inStepIndex !== new_step_index) begin
                $fatal(1, "FAIL: [REQ_STEP_INDEX_UPDATE] Expected step index %0d, got %0d", new_step_index, inStepIndex);
            end

            // Reset inValid for next test
            inValid = 0;
            #10; // Wait for one clock cycle
        end
    endtask

endmodule
