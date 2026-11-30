`timescale 1ns/1ps

module alu_adder_tb;

    reg [7:0] x;
    reg [7:0] y;
    reg carry_in;
    reg ORsel;
    reg XORsel;

    wire [8:0] carry_out;
    wire [7:0] xor_result;
    wire [7:0] or_result;
    wire [7:0] and_result;
    wire [7:0] z;

    reg [7:0] operands [0:15];

    integer i, j, mode, bit_index;
    integer checks = 0;

    alu_adder dut (
        .x(x),
        .y(y),
        .carry_in(carry_in),
        .ORsel(ORsel),
        .XORsel(XORsel),
        .carry_out(carry_out),
        .xor_result(xor_result),
        .or_result(or_result),
        .and_result(and_result),
        .z(z)
    );

    task check_adder;
        input [7:0] xv;
        input [7:0] yv;
        input cin;
        input or_mode;
        input xor_mode;

        reg [8:0] expected_carry;
        reg [7:0] expected_z;
        reg [8:0] arithmetic_sum;
        integer mask;
        integer partial_sum;
        integer b;

        begin
            // Golden RTL omits carry_in from its sensitivity
            // list. Force an operand transition before each
            // vector. See the documented benchmark discrepancy.
            x = ~xv;
            y = yv;
            carry_in = cin;
            ORsel = or_mode;
            XORsel = xor_mode;
            #1;
            x = xv;

            // Independent reference for each carry position.
            expected_carry = 0;
            expected_carry[0] = cin;

            for (b = 1; b <= 8; b = b + 1) begin
                if (or_mode) begin
                    expected_carry[b] = xv[b-1] | yv[b-1];
                end
                else begin
                    mask = (1 << b) - 1;
                    partial_sum = (xv & mask)
                                + (yv & mask)
                                + cin;

                    expected_carry[b] =
                        partial_sum >= (1 << b);
                end
            end

            expected_z = xv ^ yv;

            if (xor_mode)
                expected_z =
                    expected_z ^ expected_carry[7:0];

            arithmetic_sum =
                {1'b0, xv} + {1'b0, yv} + cin;

            #5;

            if (and_result !== (xv & yv))
                $fatal(1,
                    "FAIL: AND x=%h y=%h expected=%h actual=%h",
                    xv, yv, xv & yv, and_result);

            if (or_result !== (xv | yv))
                $fatal(1,
                    "FAIL: OR x=%h y=%h expected=%h actual=%h",
                    xv, yv, xv | yv, or_result);

            if (xor_result !== (xv ^ yv))
                $fatal(1,
                    "FAIL: XOR x=%h y=%h expected=%h actual=%h",
                    xv, yv, xv ^ yv, xor_result);

            if (carry_out !== expected_carry)
                $fatal(1,
                    "FAIL: carry x=%h y=%h cin=%b ORsel=%b expected=%h actual=%h",
                    xv, yv, cin, or_mode,
                    expected_carry, carry_out);

            if (z !== expected_z)
                $fatal(1,
                    "FAIL: z x=%h y=%h cin=%b ORsel=%b XORsel=%b expected=%h actual=%h",
                    xv, yv, cin, or_mode, xor_mode,
                    expected_z, z);

            // Cross-check normal addition using arithmetic.
            if (!or_mode && xor_mode)
                if ({carry_out[8], z} !== arithmetic_sum)
                    $fatal(1,
                        "FAIL: arithmetic sum expected=%h actual=%h",
                        arithmetic_sum, {carry_out[8], z});

            checks = checks + 1;
        end
    endtask

    initial begin

        operands[0]  = 8'h00;
        operands[1]  = 8'h01;
        operands[2]  = 8'h02;
        operands[3]  = 8'h03;
        operands[4]  = 8'h07;
        operands[5]  = 8'h0F;
        operands[6]  = 8'h10;
        operands[7]  = 8'h1F;
        operands[8]  = 8'h3F;
        operands[9]  = 8'h55;
        operands[10] = 8'h7F;
        operands[11] = 8'h80;
        operands[12] = 8'hAA;
        operands[13] = 8'hF0;
        operands[14] = 8'hFE;
        operands[15] = 8'hFF;

        // Boundary and patterned operands across every control mode.
        for (i = 0; i < 16; i = i + 1)
            for (j = 0; j < 16; j = j + 1)
                for (mode = 0; mode < 8; mode = mode + 1)
                    check_adder(
                        operands[i],
                        operands[j],
                        mode[0],
                        mode[1],
                        mode[2]
                    );

        // Exercise individual bit positions.
        for (bit_index = 0; bit_index < 8;
             bit_index = bit_index + 1) begin

            check_adder(
                8'h01 << bit_index,
                8'h01 << bit_index,
                0, 0, 1
            );

            check_adder(
                (8'h01 << bit_index) - 1,
                8'h01,
                0, 0, 1
            );
        end

        // Exercise both carry inputs with operand transitions.
        check_adder(8'h55, 8'hAA, 0, 0, 1);
        check_adder(8'h55, 8'hAA, 1, 0, 1);
        check_adder(8'h55, 8'hAA, 0, 0, 1);

        $display("PASS: alu_adder reference testbench (%0d vectors)",
                 checks);

        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "TIMEOUT: alu_adder reference testbench");
    end

endmodule
