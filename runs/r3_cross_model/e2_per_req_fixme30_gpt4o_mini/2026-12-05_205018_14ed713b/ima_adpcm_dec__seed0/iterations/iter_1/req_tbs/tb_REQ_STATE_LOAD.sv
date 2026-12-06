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
        inPCM = 0;
        inValid = 0;

        // Release reset
        #(CLK_PERIOD);
        reset = 0;

        // Test cases
        test_state_load(16'h1234, 7'd10); // Load positive predictor
        test_state_load(16'hFFFF, 7'd20); // Load negative predictor
        test_state_load(16'h0000, 7'd30); // Load zero predictor
        test_state_load(16'h5678, 7'd40); // Load priority over valid

        // End simulation
        $display("PASS: [REQ_STATE_LOAD]");
        $finish;
    end

    // Task to perform state load tests
    task test_state_load(input [15:0] predSample, input [6:0] stepIndex);
        begin
            // Set inputs
            inPredictSamp = predSample;
            inStepIndex = stepIndex;
            inStateLoad = 1; // Assert state load
            #(CLK_PERIOD); // Wait for one clock cycle

            // Check outputs
            if (reset == 0) begin
                // Check predictor sample loaded correctly
                if (dut.predictorSamp !== (predSample << 3)) begin
                    $fatal(1, "FAIL: [REQ_STATE_LOAD] Predictor sample not loaded correctly.");
                end

                // Check step index loaded correctly
                if (dut.stepIndex !== stepIndex) begin
                    $fatal(1, "FAIL: [REQ_STATE_LOAD] Step index not loaded correctly.");
                end

                // Check predictor valid flag is cleared
                if (dut.predValid !== 0) begin
                    $fatal(1, "FAIL: [REQ_STATE_LOAD] Predictor valid flag not cleared.");
                end
            end

            // Deassert state load for next test
            inStateLoad = 0;
            #(CLK_PERIOD); // Wait for one clock cycle
        end
    endtask

endmodule
