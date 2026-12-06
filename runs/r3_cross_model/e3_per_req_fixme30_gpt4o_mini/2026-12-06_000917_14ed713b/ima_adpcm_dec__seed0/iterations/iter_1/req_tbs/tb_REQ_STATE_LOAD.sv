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

        // Run test cases
        run_test_case(16'h1234, 7'd10, "Expected outSamp to be shifted positive predictor."); // load_positive_predictor
        run_test_case(16'h7FFF, 7'd5, "Expected outSamp to be shifted positive predictor."); // load_positive_predictor
        run_test_case(16'h8000, 7'd5, "Expected outSamp to be shifted negative predictor."); // load_negative_predictor
        run_test_case(16'h0000, 7'd5, "Expected outSamp to be shifted zero predictor."); // load_zero_predictor
        run_test_case(16'h1234, 7'd5, "Expected outValid to be 0 after loading state."); // load_priority_over_valid

        // Final check for all tests
        $display("PASS: [REQ_STATE_LOAD]");
        $finish;
    end

    // Task to run a test case
    task run_test_case(input logic [15:0] predictor, input logic [6:0] stepIndex, input string errorMsg);
        begin
            inStateLoad = 1;
            inPredictSamp = predictor;
            inStepIndex = stepIndex;
            #(CLK_PERIOD); // Wait for one clock cycle
            inStateLoad = 0; // Deassert state load
            #(CLK_PERIOD); // Wait for output to settle

            // Check output
            if (predictor !== 16'h0000) begin
                if (outSamp !== (predictor << 3)) 
                    $fatal(1, "FAIL: [REQ_STATE_LOAD] %s", errorMsg);
            end else begin
                if (outSamp !== (16'h0000 << 3)) 
                    $fatal(1, "FAIL: [REQ_STATE_LOAD] %s", errorMsg);
            end

            // Check outValid for priority case
            if (predictor == 16'h1234) begin
                if (outValid !== 1'b0) 
                    $fatal(1, "FAIL: [REQ_STATE_LOAD] %s", errorMsg);
            end
        end
    endtask

endmodule
