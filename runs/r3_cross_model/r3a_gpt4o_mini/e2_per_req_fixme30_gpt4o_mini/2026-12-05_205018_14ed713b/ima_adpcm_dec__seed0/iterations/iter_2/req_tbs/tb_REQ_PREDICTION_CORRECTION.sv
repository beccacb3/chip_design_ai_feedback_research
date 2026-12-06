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

    // Test procedure
    initial begin
        // Initialize signals
        reset = 1;
        inValid = 0;
        inStateLoad = 0;
        inPredictSamp = 16'h0000;
        inStepIndex = 7'h00;
        inPCM = 4'h0;

        // Hold reset for two clock cycles
        #(2 * CLK_PERIOD) reset = 0;

        // Test case 1: Subtract difference (negative dequantized value)
        inPredictSamp = 16'h1000; // Initial prediction
        inStepIndex = 7'h01;      // Initial step index
        inPCM = 4'b1000;          // Example input for subtraction
        inValid = 1;
        inStateLoad = 1;          // Load initial state
        #(CLK_PERIOD) inStateLoad = 0; // Clear load signal

        // Wait for output to settle
        #(CLK_PERIOD);
        if (outValid) begin
            // Expected output after subtraction
            if (outSamp !== 16'h0C00) // Assuming dequantized value is 16'h0400
                $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Incorrect output for subtract_difference");
        end else begin
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Output not valid after subtract_difference");
        end

        // Test case 2: Add difference (positive dequantized value)
        inPredictSamp = 16'h1000; // Reset prediction
        inStepIndex = 7'h01;      // Reset step index
        inPCM = 4'b0001;          // Example input for addition
        inValid = 1;
        inStateLoad = 1;          // Load initial state
        #(CLK_PERIOD) inStateLoad = 0; // Clear load signal

        // Wait for output to settle
        #(CLK_PERIOD);
        if (outValid) begin
            // Expected output after addition
            if (outSamp !== 16'h1400) // Assuming dequantized value is 16'h0400
                $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Incorrect output for add_difference");
        end else begin
            $fatal(1, "FAIL: [REQ_PREDICTION_CORRECTION] Output not valid after add_difference");
        end

        // If all checks pass
        $display("PASS: [REQ_PREDICTION_CORRECTION]");
        $finish;
    end

endmodule
