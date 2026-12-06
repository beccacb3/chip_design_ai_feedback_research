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
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        ALU_Op = 12'h000;

        // Reset the DUT
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

        // Test lower nibble addition
        test_lower_nibble_add(4'h5, 4'h3); // Expect DO = 8'h08, C = 0, DC = 0
        test_lower_nibble_carry(4'h8, 4'h8); // Expect DO = 8'h10, C = 1, DC = 0
        test_upper_nibble_add(4'h2, 4'h3); // Expect DO = 8'h50, C = 0, DC = 0
        test_upper_nibble_carry(4'h8, 4'h8); // Expect DO = 8'hF0, C = 1, DC = 0
        test_carry_in_set(4'h5, 4'h3, 1'b1); // Expect DO = 8'h09, C = 0, DC = 0

        $display("PASS: [REQ_ALU_ADDITION]");
        $finish;
    end

    // Task for lower nibble addition
    task test_lower_nibble_add(input logic [3:0] a, input logic [3:0] b);
        begin
            DI = {4'b0000, a}; // Set lower nibble
            KI = {4'b0000, b}; // Set lower nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #(CLK_PERIOD);
            CE = 0;

            if (DO !== 8'h08 || C !== 0 || DC !== 0) 
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower nibble addition failed");
        end
    endtask

    // Task for lower nibble carry
    task test_lower_nibble_carry(input logic [3:0] a, input logic [3:0] b);
        begin
            DI = {4'b0000, a}; // Set lower nibble
            KI = {4'b0000, b}; // Set lower nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #(CLK_PERIOD);
            CE = 0;

            if (DO !== 8'h10 || C !== 1 || DC !== 0) 
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower nibble carry failed");
        end
    endtask

    // Task for upper nibble addition
    task test_upper_nibble_add(input logic [3:0] a, input logic [3:0] b);
        begin
            DI = {a, 4'b0000}; // Set upper nibble
            KI = {b, 4'b0000}; // Set upper nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #(CLK_PERIOD);
            CE = 0;

            if (DO !== 8'h50 || C !== 0 || DC !== 0) 
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper nibble addition failed");
        end
    endtask

    // Task for upper nibble carry
    task test_upper_nibble_carry(input logic [3:0] a, input logic [3:0] b);
        begin
            DI = {a, 4'b0000}; // Set upper nibble
            KI = {b, 4'b0000}; // Set upper nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #(CLK_PERIOD);
            CE = 0;

            if (DO !== 8'hF0 || C !== 1 || DC !== 0) 
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper nibble carry failed");
        end
    endtask

    // Task for carry-in set
    task test_carry_in_set(input logic [3:0] a, input logic [3:0] b, input logic carry_in);
        begin
            DI = {4'b0000, a}; // Set lower nibble
            KI = {4'b0000, b}; // Set lower nibble
            ALU_Op = 12'b000000000001; // ALU operation for addition
            CE = 1;
            #(CLK_PERIOD);
            CE = 0;

            if (DO !== 8'h09 || C !== 0 || DC !== 0) 
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry-in set failed");
        end
    endtask

endmodule
