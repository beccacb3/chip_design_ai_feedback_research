`timescale 1ns/1ps
module p16c5x_alu_tb;
    reg Rst = 1;
    reg Clk = 0;
    reg CE = 0;
    reg [11:0] ALU_Op = 0;
    reg WE_PSW = 0;
    reg [7:0] DI = 0, KI = 0;

    wire [7:0] DO, W;
    wire Z_Tst, g, Z, DC, C;

    reg [7:0] exp_do = 0, exp_w = 0;
    reg exp_z = 0, exp_dc = 0, exp_c = 0;
    integer checks = 0;
    integer i, j, k;

    P16C5x_ALU dut (.*);
    always #10 Clk = ~Clk;

    task step(
        input [11:0] op,
        input [7:0] di,
        input [7:0] ki,
        input ce,
        input psw
    );
        reg [7:0] a, b, y, result, mask;
        reg [8:0] sum;
        reg [4:0] low_sum;
        reg next_c, next_dc, next_z, expected_g;
        reg [7:0] next_w;

        begin
            @(negedge Clk);
            Rst = 0;
            ALU_Op = op;
            DI = di;
            KI = ki;
            CE = ce;
            WE_PSW = psw;

            a = op[3] ? ki : di;
            b = op[2] ? exp_w : 0;
            y = op[1] ? ~b : b;
            sum = {1'b0,a} + {1'b0,y} + op[0];
            low_sum = {1'b0,a[3:0]} +
                      {1'b0,y[3:0]} + op[0];

            mask = 8'h01 << op[2:0];

            case (op[7:6])
                0: result = sum[7:0];
                1: case (op[1:0])
                    0: result = ~a;
                    1: result = a | b;
                    2: result = a & b;
                    3: result = a ^ b;
                endcase
                2: case (op[1:0])
                    0: result = b;
                    1: result = {a[3:0],a[7:4]};
                    2: result = {exp_c,a[7:1]};
                    3: result = {a[6:0],exp_c};
                endcase
                3: result = op[3] ?
                            (di | mask) : (di & ~mask);
            endcase

            expected_g = op[8] &&
                (op[3] ? ((di & mask) != 0) :
                         ((di & mask) == 0));

            next_w = exp_w;
            next_z = exp_z;
            next_dc = exp_dc;
            next_c = exp_c;

            if (ce) begin
                if (op[9])
                    next_w = exp_do;

                if (op[5])
                    next_z = (exp_do == 0);
                else if (psw)
                    next_z = exp_do[2];

                if (op[5] && op[4])
                    next_dc = low_sum[4];
                else if (psw)
                    next_dc = exp_do[1];

                if (op[4])
                    next_c = (op[7:6] == 0) ?
                        sum[8] :
                        ((op[1:0] == 3) ? a[7] : a[0]);
                else if (psw)
                    next_c = exp_do[0];
            end

            @(posedge Clk);
            #3;

            if ({DO,W,Z,DC,C} !==
                {result,next_w,next_z,next_dc,next_c})
                $fatal(1,
                    "FAIL: op=%h DO=%h expected=%h W=%h expected_W=%h flags=%b expected_flags=%b",
                    op, DO, result, W, next_w,
                    {Z,DC,C},{next_z,next_dc,next_c});

            if (Z_Tst !== (result == 0))
                $fatal(1, "FAIL: zero test");

            if (g !== expected_g)
                $fatal(1, "FAIL: bit test op=%h", op);

            exp_do = result;
            exp_w = next_w;
            exp_z = next_z;
            exp_dc = next_dc;
            exp_c = next_c;
            checks = checks + 1;
        end
    endtask

    initial begin
        @(posedge Clk);
        #3;
        if ({DO,W,Z,DC,C} !== 19'b0)
            $fatal(1, "FAIL: reset");

        // Load W through the registered output.
        step(12'h000,8'hA5,0,1,0);
        step(12'h200,8'h00,0,1,0);

        // Exercise all control combinations and operand patterns.
        for (i = 0; i < 1024; i = i + 1) begin
            step(i,8'h00,8'hFF,1,0);
            step(i,8'hFF,8'h00,1,1);
            step(i,8'h55,8'hAA,0,1);
            step(i,8'h0F,8'h80,1,0);
        end

        // Explicit carry and digit-carry boundaries.
        step(12'h031,8'hFF,0,1,0);
        step(12'h031,8'h0F,0,1,0);
        step(12'h031,8'h00,0,1,0);

        // Reset after activity.
        @(negedge Clk);
        Rst = 1;
        @(posedge Clk);
        #3;
        if ({DO,W,Z,DC,C} !== 19'b0)
            $fatal(1, "FAIL: reset after activity");

        $display("PASS: p16c5x_alu reference testbench (%0d vectors)",
                 checks);
        $finish;
    end

    initial begin
        #1000000;
        $fatal(1, "TIMEOUT: p16c5x_alu");
    end
endmodule
