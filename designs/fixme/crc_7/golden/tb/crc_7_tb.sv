`timescale 1ns/1ps

module crc_7_tb;

    reg        BITVAL;
    reg        Enable;
    reg        CLK;
    reg        RST;
    wire [6:0] CRC;

    integer checks = 0;
    reg [6:0] expected_crc;

    CRC_7 dut (
        .BITVAL (BITVAL),
        .Enable (Enable),
        .CLK    (CLK),
        .RST    (RST),
        .CRC    (CRC)
    );

    initial CLK = 1'b0;
    always #5 CLK = ~CLK;

    task step_and_check;
        input bit_in;
        input en_in;
        input rst_in;
        reg   inv_ref;
        reg [6:0] next_crc;
        begin
            @(negedge CLK);
            BITVAL = bit_in;
            Enable = en_in;
            RST    = rst_in;

            if (rst_in) begin
                expected_crc = 7'h00;
                #2;
                if (CRC !== expected_crc)
                    $fatal(1, "FAIL: async reset expected=%h actual=%h", expected_crc, CRC);
            end

            @(posedge CLK);
            #1;
            if (rst_in) begin
                expected_crc = 7'h00;
            end else if (en_in) begin
                inv_ref  = bit_in ^ expected_crc[6];
                next_crc[6] = expected_crc[5];
                next_crc[5] = expected_crc[4];
                next_crc[4] = expected_crc[3];
                next_crc[3] = expected_crc[2] ^ inv_ref;
                next_crc[2] = expected_crc[1];
                next_crc[1] = expected_crc[0];
                next_crc[0] = inv_ref;
                expected_crc = next_crc;
            end

            if (CRC !== expected_crc)
                $fatal(1, "FAIL: bit=%b en=%b rst=%b expected=%h actual=%h",
                       bit_in, en_in, rst_in, expected_crc, CRC);
            checks = checks + 1;
        end
    endtask

    integer i;
    reg [39:0] sd_cmd;
    reg [31:0] pattern;

    initial begin
        BITVAL = 1'b0;
        Enable = 1'b0;
        RST    = 1'b1;
        expected_crc = 7'h00;

        // Exercise async reset combinations (with Enable and BITVAL high/low).
        step_and_check(1'b0, 1'b0, 1'b1);
        step_and_check(1'b0, 1'b1, 1'b1);
        step_and_check(1'b1, 1'b0, 1'b1);
        step_and_check(1'b1, 1'b1, 1'b1);

        // Release reset while disabled with BITVAL=0 and BITVAL=1.
        step_and_check(1'b0, 1'b0, 1'b0);
        step_and_check(1'b1, 1'b0, 1'b0);

        // Known SD CMD0 (0x40_0000_0000) -> CRC7 = 7'h4A.
        sd_cmd = 40'h4000000000;
        for (i = 39; i >= 0; i = i - 1)
            step_and_check(sd_cmd[i], 1'b1, 1'b0);

        if (CRC !== 7'h4A)
            $fatal(1, "FAIL: SD CMD0 CRC7 expected=4a actual=%h", CRC);

        // Hold CRC when disabled with non-zero CRC and both BITVAL values.
        step_and_check(1'b0, 1'b0, 1'b0);
        step_and_check(1'b1, 1'b0, 1'b0);

        // Reset mid-stream with Enable=1 and BITVAL=1.
        step_and_check(1'b1, 1'b1, 1'b1);
        step_and_check(1'b0, 1'b0, 1'b0);

        // Known SD CMD17 (0x51_0000_0000) -> CRC7 = 7'h2A.
        sd_cmd = 40'h5100000000;
        for (i = 39; i >= 0; i = i - 1)
            step_and_check(sd_cmd[i], 1'b1, 1'b0);

        if (CRC !== 7'h2A)
            $fatal(1, "FAIL: SD CMD17 CRC7 expected=2a actual=%h", CRC);

        // Exercise all (BITVAL, CRC[6]) feedback combinations thoroughly.
        pattern = 32'hA5F0_3C96;
        for (i = 31; i >= 0; i = i - 1) begin
            step_and_check(pattern[i], 1'b1, 1'b0);
            if ((i % 7) == 0)
                step_and_check(~pattern[i], 1'b0, 1'b0);
        end

        // Stream of all ones and all zeros to ensure MSB=1 and MSB=0 with both BITVALs.
        for (i = 0; i < 12; i = i + 1)
            step_and_check(1'b1, 1'b1, 1'b0);
        for (i = 0; i < 12; i = i + 1)
            step_and_check(1'b0, 1'b1, 1'b0);

        // Async reset pulse between clock edges while CRC is non-zero.
        step_and_check(1'b1, 1'b1, 1'b0);
        #2;
        RST = 1'b1;
        expected_crc = 7'h00;
        #2;
        if (CRC !== 7'h00)
            $fatal(1, "FAIL: asynchronous reset between edges failed, actual=%h", CRC);
        checks = checks + 1;

        $display("PASS: crc_7 reference testbench (%0d checks)", checks);
        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "TIMEOUT: crc_7 reference testbench");
    end

endmodule
