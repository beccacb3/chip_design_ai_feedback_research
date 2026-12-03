`timescale 1ns/1ps

module mdio_slave_tb;

    localparam [4:0] DEV_ADDR   = 5'b10101;
    localparam [4:0] WRONG_ADDR = 5'b01010;

    reg         reset;
    reg         mdc;
    reg         master_oe;
    reg         master_out;
    wire        mdio;
    reg  [4:0]  dev_addr;
    wire [4:0]  reg_addr;
    wire        reg_read;
    wire        reg_write;
    wire [15:0] reg_dout;
    reg  [15:0] reg_din;

    pullup (mdio);
    assign mdio = master_oe ? master_out : 1'bz;

    integer checks = 0;

    mdio_slave dut (
        .reset     (reset),
        .mdc       (mdc),
        .mdio      (mdio),
        .dev_addr  (dev_addr),
        .reg_addr  (reg_addr),
        .reg_read  (reg_read),
        .reg_write (reg_write),
        .reg_dout  (reg_dout),
        .reg_din   (reg_din)
    );

    // 20ns period so #(5) MDIO output delay settles well before next posedge mdc.
    initial mdc = 1'b0;
    always #10 mdc = ~mdc;

    task send_bit;
        input oe;
        input bit_val;
        begin
            @(negedge mdc);
            master_oe  = oe;
            master_out = bit_val;
            @(posedge mdc);
            #1;
        end
    endtask

    task send_preamble;
        input integer count;
        integer k;
        begin
            for (k = 0; k < count; k = k + 1)
                send_bit(1'b1, 1'b1);
        end
    endtask

    task send_bits5;
        input [4:0] val;
        integer k;
        begin
            for (k = 4; k >= 0; k = k - 1)
                send_bit(1'b1, val[k]);
        end
    endtask

    task send_bits16;
        input [15:0] val;
        integer k;
        begin
            for (k = 15; k >= 0; k = k - 1)
                send_bit(1'b1, val[k]);
        end
    endtask

    task do_write_frame;
        input [4:0]  phy;
        input [4:0]  raddr;
        input [15:0] wdata;
        input        expect_match;
        begin
            send_preamble(32);
            send_bit(1'b1, 1'b0); // ST[1] = 0
            send_bit(1'b1, 1'b1); // ST[0] = 1
            send_bit(1'b1, 1'b0); // OP[1] = 0 (write)
            send_bit(1'b1, 1'b1); // OP[0] = 1
            send_bits5(phy);
            send_bits5(raddr);
            send_bit(1'b1, 1'b1); // TA[1] = 1
            send_bit(1'b1, 1'b0); // TA[0] = 0
            send_bits16(wdata);

            // On the edge completing bit 0 of data, mdio_run[16] (reg_write) asserts!
            if (expect_match) begin
                if (reg_write !== 1'b1)
                    $fatal(1, "FAIL: reg_write not asserted after write frame");
                if (reg_addr !== raddr)
                    $fatal(1, "FAIL: write reg_addr expected=%h actual=%h", raddr, reg_addr);
                if (reg_dout !== wdata)
                    $fatal(1, "FAIL: write reg_dout expected=%h actual=%h", wdata, reg_dout);
            end else begin
                if (reg_write !== 1'b0)
                    $fatal(1, "FAIL: reg_write unexpectedly asserted on PHY mismatch");
            end

            // Return to idle.
            send_bit(1'b0, 1'b1);
            if (reg_write !== 1'b0)
                $fatal(1, "FAIL: reg_write did not deassert after write completion");
            checks = checks + 1;
        end
    endtask

    task do_read_frame;
        input  [4:0]  phy;
        input  [4:0]  raddr;
        input  [15:0] din_val;
        input         expect_match;
        reg    [15:0] captured;
        integer       k;
        reg           saw_reg_read;
        begin
            reg_din      = din_val;
            captured     = 16'h0000;
            saw_reg_read = 1'b0;

            send_preamble(32);
            send_bit(1'b1, 1'b0); // ST[1] = 0
            send_bit(1'b1, 1'b1); // ST[0] = 1
            send_bit(1'b1, 1'b1); // OP[1] = 1 (read)
            send_bit(1'b1, 1'b0); // OP[0] = 0
            send_bits5(phy);
            send_bits5(raddr);

            // Turnaround cycle 0: master releases MDIO (pulled high -> mdio == 1).
            // During mdio_run[7] with mdio == 1, reg_read asserts combinationally!
            @(negedge mdc);
            master_oe = 1'b0;
            #2;
            if (reg_read)
                saw_reg_read = 1'b1;
            @(posedge mdc);
            #6; // Wait past #(5) MDIO output delay: slave enters mdio_run[8] and drives TA1 = 0!
            if (reg_read)
                saw_reg_read = 1'b1;

            if (expect_match) begin
                if (!saw_reg_read)
                    $fatal(1, "FAIL: reg_read did not assert during read turnaround");
                if (reg_addr !== raddr)
                    $fatal(1, "FAIL: read reg_addr expected=%h actual=%h", raddr, reg_addr);
                if (mdio !== 1'b0)
                    $fatal(1, "FAIL: slave did not drive TA1=0 on MDIO, actual=%b", mdio);
            end else begin
                if (saw_reg_read)
                    $fatal(1, "FAIL: reg_read unexpectedly asserted on PHY mismatch");
            end

            // Turnaround cycle 1 posedge: slave latches reg_din and moves to mdio_run[9],
            // driving reg_in[15] (MSB) after #(5).
            @(posedge mdc);
            for (k = 15; k >= 0; k = k - 1) begin
                #7; // Sample slave-driven MDIO after #(5) delay, before next posedge.
                captured[k] = mdio;
                @(posedge mdc);
            end
            #7; // Slave returns to idle (cd_oe=1, mdio pulled high).

            if (expect_match) begin
                if (captured !== din_val)
                    $fatal(1, "FAIL: read data mismatch raddr=%0d expected=%h actual=%h",
                           raddr, din_val, captured);
                if (reg_read !== 1'b0)
                    $fatal(1, "FAIL: reg_read remained asserted after read");
            end
            checks = checks + 1;
        end
    endtask

    initial begin
        reset      = 1'b1;
        master_oe  = 1'b1;
        master_out = 1'b1;
        dev_addr   = DEV_ADDR;
        reg_din    = 16'h0000;

        // 1. Reset with MDIO high and MDIO low.
        send_bit(1'b1, 1'b1);
        send_bit(1'b1, 1'b0);
        if (reg_addr !== 5'h00 || reg_dout !== 16'h0000 || reg_read !== 1'b0 || reg_write !== 1'b0)
            $fatal(1, "FAIL: reset outputs invalid");
        checks = checks + 1;

        @(negedge mdc);
        reset = 1'b0;
        send_bit(1'b0, 1'b1); // idle with driver disabled

        // 2. Valid WRITE frames: reg 0 (0x0000), reg 15 (0xFFFF), reg 31 (0x5AC3).
        do_write_frame(DEV_ADDR, 5'd0,  16'h0000, 1'b1);
        do_write_frame(DEV_ADDR, 5'd15, 16'hFFFF, 1'b1);
        do_write_frame(DEV_ADDR, 5'd31, 16'h5AC3, 1'b1);

        // 3. Valid READ frames: reg 0 (0x0000), reg 15 (0xFFFF), reg 31 (0xA53C).
        do_read_frame(DEV_ADDR, 5'd0,  16'h0000, 1'b1);
        do_read_frame(DEV_ADDR, 5'd15, 16'hFFFF, 1'b1);
        do_read_frame(DEV_ADDR, 5'd31, 16'hA53C, 1'b1);

        // 4. PHY address mismatches for both READ and WRITE.
        do_read_frame(WRONG_ADDR,  5'd5, 16'h1234, 1'b0);
        do_write_frame(WRONG_ADDR, 5'd5, 16'h5678, 1'b0);

        // 5. Protocol error / abort scenarios to hit all error branches.
        // 5a. Interrupted preamble (10 ones then 0).
        send_preamble(10);
        send_bit(1'b1, 1'b0);
        send_bit(1'b0, 1'b1);

        // 5b. Invalid second start bit (ST = 00).
        send_preamble(32);
        send_bit(1'b1, 1'b0);
        send_bit(1'b1, 1'b0);
        send_bit(1'b0, 1'b1);

        // 5c. Invalid read opcode (OP = 11).
        send_preamble(32);
        send_bit(1'b1, 1'b0);
        send_bit(1'b1, 1'b1);
        send_bit(1'b1, 1'b1);
        send_bit(1'b1, 1'b1);
        send_bit(1'b0, 1'b1);

        // 5d. Invalid write opcode (OP = 00).
        send_preamble(32);
        send_bit(1'b1, 1'b0);
        send_bit(1'b1, 1'b1);
        send_bit(1'b1, 1'b0);
        send_bit(1'b1, 1'b0);
        send_bit(1'b0, 1'b1);

        // 5e. Invalid read turnaround (master drives 0 during mdio_run[7]).
        send_preamble(32);
        send_bit(1'b1, 1'b0); send_bit(1'b1, 1'b1);
        send_bit(1'b1, 1'b1); send_bit(1'b1, 1'b0);
        send_bits5(DEV_ADDR); send_bits5(5'd3);
        send_bit(1'b1, 1'b0); // invalid TA0=0 for read
        if (reg_read !== 1'b0)
            $fatal(1, "FAIL: reg_read asserted on invalid read TA0");
        send_bit(1'b0, 1'b1);

        // 5f. Invalid write turnaround first bit (TA[1] = 0 during mdio_run[13]).
        send_preamble(32);
        send_bit(1'b1, 1'b0); send_bit(1'b1, 1'b1);
        send_bit(1'b1, 1'b0); send_bit(1'b1, 1'b1);
        send_bits5(DEV_ADDR); send_bits5(5'd4);
        send_bit(1'b1, 1'b0); // invalid TA[1]=0
        send_bit(1'b0, 1'b1);

        // 5g. Invalid write turnaround second bit (TA[0] = 1 during mdio_run[14]).
        send_preamble(32);
        send_bit(1'b1, 1'b0); send_bit(1'b1, 1'b1);
        send_bit(1'b1, 1'b0); send_bit(1'b1, 1'b1);
        send_bits5(DEV_ADDR); send_bits5(5'd4);
        send_bit(1'b1, 1'b1); // valid TA[1]=1
        send_bit(1'b1, 1'b1); // invalid TA[0]=1
        send_bit(1'b0, 1'b1);
        checks = checks + 7;

        // 6. Verify clean recovery with one more valid write after all errors.
        do_write_frame(DEV_ADDR, 5'd12, 16'hCAFE, 1'b1);

        $display("PASS: mdio_slave reference testbench (%0d checks)", checks);
        $finish;
    end

    initial begin
        #1000000;
        $fatal(1, "TIMEOUT: mdio_slave reference testbench");
    end

endmodule
