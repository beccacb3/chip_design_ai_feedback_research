module tb_REQ_STEP_SIZE_LOOKUP;

    // DUT signals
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

    // DUT instance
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

    // Step size lookup table
    localparam logic [15:0] step_size_table [0:88] = {
        16'd7, 16'd8, 16'd9, 16'd10, 16'd11, 16'd12, 16'd13, 16'd14, 16'd15,
        16'd16, 16'd17, 16'd18, 16'd19, 16'd20, 16'd21, 16'd22, 16'd23,
        16'd24, 16'd25, 16'd26, 16'd27, 16'd28, 16'd29, 16'd30, 16'd31,
        16'd32, 16'd33, 16'd34, 16'd35, 16'd36, 16'd37, 16'd38, 16'd39,
        16'd40, 16'd41, 16'd42, 16'd43, 16'd44, 16'd45, 16'd46, 16'd47,
        16'd48, 16'd49, 16'd50, 16'd51, 16'd52, 16'd53, 16'd54, 16'd55,
        16'd56, 16'd57, 16'd58, 16'd59, 16'd60, 16'd61, 16'd62, 16'd63,
        16'd64, 16'd65, 16'd66, 16'd67, 16'd68, 16'd69, 16'd70, 16'd71,
        16'd72, 16'd73, 16'd74, 16'd75, 16'd76, 16'd77, 16'd78, 16'd79,
        16'd80, 16'd81, 16'd82, 16'd83, 16'd84, 16'd85, 16'd86, 16'd87,
        16'd88, 16'd89, 16'd90, 16'd91, 16'd92, 16'd93, 16'd94, 16'd95,
        16'd96, 16'd97, 16'd98, 16'd99, 16'd100, 16'd101, 16'd102, 16'd103,
        16'd104, 16'd105, 16'd106, 16'd107, 16'd108, 16'd109, 16'd110, 16'd111,
        16'd112, 16'd113, 16'd114, 16'd115, 16'd116, 16'd117, 16'd118, 16'd119,
        16'd120, 16'd121, 16'd122, 16'd123, 16'd124, 16'd125, 16'd126, 16'd127
    };
    localparam logic [15:0] max_step_size = 16'd127;

    // Clock generation
    initial begin
        clock = 0;
        forever #5 clock = ~clock;
    end

    // Test procedure
    initial begin
        reset = 1;
        inStateLoad = 0;
        inValid = 0;
        inPCM = 4'b0000; // Initialize inPCM to a known value
        #10 reset = 0;

        // Test cases for step index
        test_step_index(0);          // step_index_zero
        test_step_index(88);         // step_index_max
        test_step_index(100);        // step_index_out_of_range
        test_step_index(50);         // step_index_intermediate

        $display("PASS: [REQ_STEP_SIZE_LOOKUP]");
        $finish;
    end

    // Task to test step index
    task test_step_index(input logic [6:0] step_index);
        logic [15:0] expected_step_size;
        inStepIndex = step_index;
        inPredictSamp = 16'd0; // Initial predicted sample
        inStateLoad = 1;
        #10 inStateLoad = 0; // Load state

        // Wait for output to be valid
        wait(outValid);
        #1; // Ensure output is stable

        // Determine expected step size
        if (step_index < 89) 
            expected_step_size = step_size_table[step_index];
        else 
            expected_step_size = max_step_size;

        // Check expected step size
        if (expected_step_size !== outSamp) 
            $fatal(1, "FAIL: [REQ_STEP_SIZE_LOOKUP] Expected step size %0d, got %0d", expected_step_size, outSamp);
    endtask

endmodule
