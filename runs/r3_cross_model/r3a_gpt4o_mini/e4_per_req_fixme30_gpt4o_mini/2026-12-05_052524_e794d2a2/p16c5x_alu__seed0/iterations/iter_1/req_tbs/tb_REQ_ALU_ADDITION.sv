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
        // Reset DUT
        Rst = 1;
        CE = 0;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        ALU_Op = 12'h000;
        #(CLK_PERIOD);
        Rst = 0;
        #(CLK_PERIOD);

        // Test scenarios
        lower_nibble_add(8'h0F, 8'h01); // Lower nibble addition without carry
        lower_nibble_carry(8'h0F, 8'h01); // Lower nibble addition with carry
        upper_nibble_add(8'hF0, 8'h01); // Upper nibble addition without carry
        upper_nibble_carry(8'hF0, 8'h01); // Upper nibble addition with carry
        carry_in_set(8'h0F, 8'h01); // Addition with carry-in set

        $display("PASS: [REQ_ALU_ADDITION]");
        $finish;
    end

    // Task for lower nibble addition
    task lower_nibble_add(input [7:0] a, input [7:0] b);
        begin
            Rst = 1; #(CLK_PERIOD);
            Rst = 0; #(CLK_PERIOD);
            DI = a;
            KI = b;
            ALU_Op = 12'b000000000001; // ALU operation code for addition
            CE = 1; #(CLK_PERIOD);
            CE = 0; #(CLK_PERIOD);

            // Check results
            if (DO !== (a + b)) begin
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add failed");
            end
            if (Z !== ((DO == 8'h00) ? 1'b1 : 1'b0)) begin
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_add Z flag incorrect");
            end
        end
    endtask

    // Task for lower nibble carry
    task lower_nibble_carry(input [7:0] a, input [7:0] b);
        begin
            Rst = 1; #(CLK_PERIOD);
            Rst = 0; #(CLK_PERIOD);
            DI = a;
            KI = b;
            ALU_Op = 12'b000000000001; // ALU operation code for addition
            CE = 1; #(CLK_PERIOD);
            CE = 0; #(CLK_PERIOD);

            // Check carry flag
            if ((a[3:0] + b[3:0]) > 4'b1111) begin
                if (C !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry failed");
                end
            end else begin
                if (C !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_ALU_ADDITION] lower_nibble_carry should be 0");
                end
            end
        end
    endtask

    // Task for upper nibble addition
    task upper_nibble_add(input [7:0] a, input [7:0] b);
        begin
            Rst = 1; #(CLK_PERIOD);
            Rst = 0; #(CLK_PERIOD);
            DI = a;
            KI = b;
            ALU_Op = 12'b000000000001; // ALU operation code for addition
            CE = 1; #(CLK_PERIOD);
            CE = 0; #(CLK_PERIOD);

            // Check results
            if (DO !== (a + b)) begin
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add failed");
            end
            if (Z !== ((DO == 8'h00) ? 1'b1 : 1'b0)) begin
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_add Z flag incorrect");
            end
        end
    endtask

    // Task for upper nibble carry
    task upper_nibble_carry(input [7:0] a, input [7:0] b);
        begin
            Rst = 1; #(CLK_PERIOD);
            Rst = 0; #(CLK_PERIOD);
            DI = a;
            KI = b;
            ALU_Op = 12'b000000000001; // ALU operation code for addition
            CE = 1; #(CLK_PERIOD);
            CE = 0; #(CLK_PERIOD);

            // Check carry flag
            if ((a[7:4] + b[7:4]) > 4'b1111) begin
                if (C !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry failed");
                end
            end else begin
                if (C !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_ALU_ADDITION] upper_nibble_carry should be 0");
                end
            end
        end
    endtask

    // Task for carry-in set
    task carry_in_set(input [7:0] a, input [7:0] b);
        begin
            Rst = 1; #(CLK_PERIOD);
            Rst = 0; #(CLK_PERIOD);
            DI = a;
            KI = b;
            ALU_Op = 12'b000000000001; // ALU operation code for addition
            CE = 1; #(CLK_PERIOD);
            CE = 0; #(CLK_PERIOD);

            // Check results with carry-in
            if (DO !== (a + b + 1)) begin
                $fatal(1, "FAIL: [REQ_ALU_ADDITION] carry_in_set failed");
            end
        end
    endtask

endmodule
