module tb_REQ_STEP_DELTA_LOOKUP;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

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

        // Release reset
        #(CLK_PERIOD) reset = 0;

        // Test cases for delta codes
        check_delta_code(4'b0000, 5'd31); // delta_code_0
        check_delta_code(4'b0001, 5'd31); // delta_code_1
        check_delta_code(4'b0010, 5'd31); // delta_code_2
        check_delta_code(4'b0011, 5'd31); // delta_code_3
        check_delta_code(4'b0100, 5'd2);   // delta_code_4
        check_delta_code(4'b0101, 5'd4);   // delta_code_5
        check_delta_code(4'b0110, 5'd6);   // delta_code_6
        check_delta_code(4'b0111, 5'd8);   // delta_code_7

        // If all checks pass
        $display("PASS: [REQ_STEP_DELTA_LOOKUP]");
        $finish;
    end

    // Task to check delta codes
    task check_delta_code(input logic [3:0] code, input logic [4:0] expected_delta);
        begin
            // Apply input
            inPCM = code;
            inValid = 1;
            #(CLK_PERIOD); // Wait for a clock cycle
            inValid = 0; // Deassert inValid

            // Check the output after the valid signal is deasserted
            #(CLK_PERIOD); // Wait for output to settle

            // Check the expected delta
            if (dut.stepDelta !== expected_delta) begin
                $fatal(1, "FAIL: [REQ_STEP_DELTA_LOOKUP] Expected delta %0d, got %0d for code %b", expected_delta, dut.stepDelta, code);
            end
        end
    endtask

endmodule
