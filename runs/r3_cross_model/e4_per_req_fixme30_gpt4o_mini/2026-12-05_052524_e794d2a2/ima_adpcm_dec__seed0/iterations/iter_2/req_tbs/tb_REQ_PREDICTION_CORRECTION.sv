module tb_REQ_PREDICTION_CORRECTION;

    // Parameters
    localparam CLK_PERIOD = 10;

    // DUT Signals
    reg         clock;
    reg         reset;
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

    // Task to load initial state
    task load_initial_state(input [15:0] predSamp, input [6:0] stepIdx);
        begin
            inPredictSamp = predSamp;
            inStepIndex = stepIdx;
            inStateLoad = 1; // Load initial state
            #(CLK_PERIOD) inStateLoad = 0; // Release state load
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inPCM = 4'h0;

        // Release reset
        #(CLK_PERIOD) reset = 0;

        // Load initial state
        load_initial_state(16'h1000, 7'h01);

        // Test case 1: Subtract difference (negative dequantized value)
        inPCM = 4'b1000; // Example input indicating a negative difference
        inValid = 1;
        #(CLK_PERIOD); // Wait for one clock cycle
        inValid = 0; // Reset inValid after one clock cycle

        // Check output after processing
        #(CLK_PERIOD); // Wait for output to settle
        if (outValid) begin
            if (outSamp !== (16'h1000 - 128)) begin
                $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Incorrect output for subtract_difference");
            end
        end else begin
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Output not valid after subtract_difference");
        end

        // Reset for next test case
        reset = 1;
        #(CLK_PERIOD) reset = 0;

        // Load initial state again
        load_initial_state(16'h1000, 7'h01);

        // Test case 2: Add difference (positive dequantized value)
        inPCM = 4'b0010; // Example input indicating a positive difference
        inValid = 1;
        #(CLK_PERIOD); // Wait for one clock cycle
        inValid = 0; // Reset inValid after one clock cycle

        // Check output after processing
        #(CLK_PERIOD); // Wait for output to settle
        if (outValid) begin
            if (outSamp !== (16'h1000 + 128)) begin
                $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Incorrect output for add_difference");
            end
        end else begin
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Output not valid after add_difference");
        end

        // If all tests pass
        $display("PASS: [REQ_PREDICTION_CORRECTION]");
        $finish;
    end

endmodule
