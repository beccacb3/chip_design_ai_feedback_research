module tb_REQ_ALU_ADDITION;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT signals
    reg Rst;
    reg Clk;
    reg CE;
    reg [11:0] ALU_Op;
    reg WE_PSW;
    reg [7:0] DI;
    reg [7:0] KI;
    wire [7:0] DO;
    wire Z_Tst;
    wire g;
    wire [7:0] W;
    wire Z;
    wire DC;
    wire C;

    // Instantiate the DUT
    P16C5x_ALU dut (
        .Rst(Rst),
        .Clk(Clk),
        .CE(CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI(DI),
        .KI(KI),
        .DO(DO),
        .Z_Tst(Z_Tst),
        .g(g),
        .W(W),
        .Z(Z),
        .DC(DC),
        .C(C)
    );

    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1;
        CE = 0;
        ALU_Op = 12'b0;
        WE_PSW = 0;
        DI = 8'b0;
        KI = 8'b0;

        // Reset the DUT
        #CLK_PERIOD;
        Rst = 0;
        #CLK_PERIOD;

        // Test cases
        lower_nibble_add(4'd5, 4'd3); // Expect 8'd8, C3 = 0
        lower_nibble_carry(4'd8, 4'd8); // Expect 8'd0, C3 = 1
        upper_nibble_add(4'd1, 4'd1); // Expect 8'd16, C7 = 0
        upper_nibble_carry(4'd7, 4'd1); // Expect 8'd0, C7 = 1
        carry_in_set(4'd5, 4'd3, 1'b1); // Expect 8'd9, C3 = 0

        $display("PASS: [REQ_ALU_ADDITION]");
        $finish;
    end

    // Task for lower nibble addition
    task lower_nibble_add(input logic [3:0] a, input logic [3:0] b);
        begin
            DI = {4'b0, a}; // Lower nibble
            KI = {4'b0, b}; // Lower nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #CLK_PERIOD;
            CE = 0;

            // Check results
            if (DO !== 8'd8) 
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add failed");
            if (DC !== 1'b0) 
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add carry flag failed");
        end
    endtask

    // Task for lower nibble carry
    task lower_nibble_carry(input logic [3:0] a, input logic [3:0] b);
        begin
            DI = {4'b0, a}; // Lower nibble
            KI = {4'b0, b}; // Lower nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #CLK_PERIOD;
            CE = 0;

            // Check results
            if (DO !== 8'd0) 
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry failed");
            if (DC !== 1'b1) 
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry carry flag failed");
        end
    endtask

    // Task for upper nibble addition
    task upper_nibble_add(input logic [3:0] a, input logic [3:0] b);
        begin
            DI = {a, 4'b0}; // Upper nibble
            KI = {b, 4'b0}; // Upper nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #CLK_PERIOD;
            CE = 0;

            // Check results
            if (DO !== 8'd16) 
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add failed");
            if (C !== 1'b0) 
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add carry flag failed");
        end
    endtask

    // Task for upper nibble carry
    task upper_nibble_carry(input logic [3:0] a, input logic [3:0] b);
        begin
            DI = {a, 4'b0}; // Upper nibble
            KI = {b, 4'b0}; // Upper nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #CLK_PERIOD;
            CE = 0;

            // Check results
            if (DO !== 8'd0) 
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry failed");
            if (C !== 1'b1) 
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry carry flag failed");
        end
    endtask

    // Task for carry-in set
    task carry_in_set(input logic [3:0] a, input logic [3:0] b, input logic carry_in);
        begin
            DI = {4'b0, a}; // Lower nibble
            KI = {4'b0, b}; // Lower nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #CLK_PERIOD;
            CE = 0;

            // Check results
            if (DO !== 8'd9) 
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set failed");
            if (DC !== 1'b0) 
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set carry flag failed");
        end
    endtask

endmodule
