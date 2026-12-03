`timescale 1ns/1ps

module spi_master_tb;

    reg        clk;
    reg        rst;
    reg  [7:0] tx_bus;
    wire [7:0] data;
    reg        wr;
    reg        rd;
    wire       buffempty;
    reg  [2:0] prescaller;
    wire       sck;
    wire       mosi;
    reg        miso;
    wire       ss;
    reg        lsbfirst;
    reg  [1:0] mode;
    wire       senderr;
    reg        res_senderr;
    wire       charreceived;

    assign data = rd ? 8'bz : tx_bus;

    integer checks = 0;

    spi_master #(.WORD_LEN(8), .PRESCALLER_SIZE(8)) dut (
        .clk          (clk),
        .rst          (rst),
        .data         (data),
        .wr           (wr),
        .rd           (rd),
        .buffempty    (buffempty),
        .prescaller   (prescaller),
        .sck          (sck),
        .mosi         (mosi),
        .miso         (miso),
        .ss           (ss),
        .lsbfirst     (lsbfirst),
        .mode         (mode),
        .senderr      (senderr),
        .res_senderr  (res_senderr),
        .charreceived (charreceived)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Helper: write one byte via rising edge of wr.
    task pulse_wr;
        input [7:0] val;
        input [2:0] psc;
        begin
            @(negedge clk);
            tx_bus     = val;
            prescaller = psc;
            #1;
            wr = 1'b1;
            #2;
            wr = 1'b0;
            #1;
        end
    endtask

    // Helper: read received byte via rising edge of rd.
    task pulse_rd;
        output [7:0] val;
        begin
            @(negedge clk);
            rd = 1'b1;
            #2;
            val = data;
            #1;
            rd = 1'b0;
            #1;
        end
    endtask

    // Compute expected received byte given RTL's shift-in rules:
    //   lsbfirst == 0: shift_reg_in <= {miso, shift_reg_in[7:1]}  (8 samples)
    //   lsbfirst == 1: shift_reg_in <= {shift_reg_in[6:0], miso}  (8 samples)
    // And verify MOSI and SCK transitions during the transfer.
    task run_transfer;
        input [1:0] m_in;
        input       lsb_in;
        input [2:0] psc_in;
        input [7:0] tx_in;
        input [7:0] miso_seq; // bit[0] fed on 1st sample, ..., bit[7] on 8th sample

        integer     guard;
        integer     sample_idx;
        reg   [7:0] exp_rx;
        reg   [7:0] got_rx;
        reg         prev_sck;
        integer     sck_edges;
        reg         seen_ss_low;
        reg   [7:0] psc_limit;
        reg   [7:0] psc_cnt;
        reg   [4:0] sck_cnt;
        begin
            case (psc_in)
                3'd0: psc_limit = 8'd1;
                3'd1: psc_limit = 8'd3;
                3'd2: psc_limit = 8'd7;
                3'd3: psc_limit = 8'd15;
                3'd4: psc_limit = 8'd31;
                3'd5: psc_limit = 8'd63;
                3'd6: psc_limit = 8'd127;
                3'd7: psc_limit = 8'd255;
            endcase

            @(negedge clk);
            mode     = m_in;
            lsbfirst = lsb_in;
            miso     = miso_seq[0];

            // Verify idle state before starting.
            if (ss !== 1'b1 || buffempty !== 1'b1 || mosi !== 1'b1)
                $fatal(1, "FAIL: idle state invalid ss=%b buffempty=%b mosi=%b", ss, buffempty, mosi);

            pulse_wr(tx_in, psc_in);
            if (buffempty !== 1'b0)
                $fatal(1, "FAIL: buffempty should drop after wr");

            // Wait for state_idle -> state_busy transition on posedge clk.
            @(posedge clk);
            #1;
            if (ss !== 1'b0 || buffempty !== 1'b1)
                $fatal(1, "FAIL: expected ss=0 and buffempty=1 after start (mode=%0d lsb=%b)", m_in, lsb_in);

            // Check initial MOSI for CPHA=0 modes.
            if (!m_in[0]) begin
                if (mosi !== (lsb_in ? tx_in[0] : tx_in[7]))
                    $fatal(1, "FAIL: initial MOSI mismatch for mode=%0d lsb=%b expected=%b actual=%b",
                           m_in, lsb_in, (lsb_in ? tx_in[0] : tx_in[7]), mosi);
            end

            exp_rx      = 8'h00;
            sample_idx  = 0;
            psc_cnt     = 8'd0;
            sck_cnt     = 5'd0;
            prev_sck    = sck;
            sck_edges   = 0;
            seen_ss_low = 1'b1;
            guard       = 0;

            while (ss == 1'b0 && guard < 10000) begin
                @(negedge clk);
                miso = (sample_idx < 8) ? miso_seq[sample_idx] : 1'b0;
                @(posedge clk);
                if (psc_cnt != psc_limit) begin
                    psc_cnt = psc_cnt + 8'd1;
                end else begin
                    psc_cnt = 8'd0;
                    if (sck_cnt[0] == m_in[0]) begin
                        if (!lsb_in)
                            exp_rx = {miso, exp_rx[7:1]};
                        else
                            exp_rx = {exp_rx[6:0], miso};
                        sample_idx = sample_idx + 1;
                    end
                    sck_cnt = sck_cnt + 5'd1;
                end
                #1;
                if (sck !== prev_sck) begin
                    sck_edges = sck_edges + 1;
                    prev_sck  = sck;
                end
                guard = guard + 1;
            end

            if (guard >= 10000 || ss !== 1'b1)
                $fatal(1, "FAIL: transfer did not complete for mode=%0d lsb=%b psc=%0d", m_in, lsb_in, psc_in);
            if (sck_edges < 16)
                $fatal(1, "FAIL: too few SCK edges (%0d) for mode=%0d psc=%0d", sck_edges, m_in, psc_in);
            if (charreceived !== 1'b1)
                $fatal(1, "FAIL: charreceived not asserted after transfer");

            pulse_rd(got_rx);
            if (got_rx !== exp_rx)
                $fatal(1, "FAIL: RX mismatch mode=%0d lsb=%b psc=%0d expected=%h actual=%h",
                       m_in, lsb_in, psc_in, exp_rx, got_rx);
            if (charreceived !== 1'b0)
                $fatal(1, "FAIL: charreceived did not clear after rd");

            checks = checks + 1;
        end
    endtask

    reg [7:0] rx_tmp;
    integer   g2;

    initial begin
        rst         = 1'b1;
        tx_bus      = 8'h00;
        wr          = 1'b0;
        rd          = 1'b0;
        prescaller  = 3'b000;
        miso        = 1'b0;
        lsbfirst    = 1'b0;
        mode        = 2'b00;
        res_senderr = 1'b0;

        repeat (3) @(posedge clk);
        #1;
        if (ss !== 1'b1 || buffempty !== 1'b1 || senderr !== 1'b0 || charreceived !== 1'b0 || mosi !== 1'b1)
            $fatal(1, "FAIL: reset outputs invalid");
        checks = checks + 1;

        @(negedge clk);
        rst = 1'b0;
        @(posedge clk);

        // 1. Exercise all 8 (mode, lsbfirst) pairs AND all 8 prescaler values (0..7).
        run_transfer(2'b00, 1'b0, 3'd0, 8'hA5, 8'b1010_0101);
        run_transfer(2'b00, 1'b1, 3'd1, 8'h5A, 8'b0101_1010);
        run_transfer(2'b01, 1'b0, 3'd2, 8'h3C, 8'b1100_0011);
        run_transfer(2'b01, 1'b1, 3'd3, 8'hC3, 8'b0011_1100);
        run_transfer(2'b10, 1'b0, 3'd4, 8'hF0, 8'b1001_0110);
        run_transfer(2'b10, 1'b1, 3'd5, 8'h0F, 8'b0110_1001);
        run_transfer(2'b11, 1'b0, 3'd6, 8'h96, 8'b1111_0000);
        run_transfer(2'b11, 1'b1, 3'd7, 8'h69, 8'b0000_1111);

        // 2. Back-to-back queued transfer without reading between words:
        //    hits word_complete_queued_data AND completion_with_unread_character.
        @(negedge clk);
        mode     = 2'b00;
        lsbfirst = 1'b0;
        miso     = 1'b1;
        pulse_wr(8'h12, 3'd0);
        @(posedge clk); // starts byte 1, buffempty becomes 1
        #1;
        pulse_wr(8'h34, 3'd0); // queue byte 2 while busy!
        if (buffempty !== 1'b0)
            $fatal(1, "FAIL: expected buffempty=0 after queueing 2nd byte");

        // Wait for byte 1 to finish and byte 2 to start (ss stays low, charreceived becomes 1).
        g2 = 0;
        while (charreceived == 1'b0 && g2 < 200) begin
            @(posedge clk);
            #1;
            g2 = g2 + 1;
        end
        if (charreceived !== 1'b1)
            $fatal(1, "FAIL: byte 1 did not set charreceived");

        // Do NOT read byte 1 — queue stays active, byte 2 finishes with charreceived still high!
        g2 = 0;
        while (ss == 1'b0 && g2 < 200) begin
            @(posedge clk);
            #1;
            g2 = g2 + 1;
        end
        if (ss !== 1'b1 || charreceived !== 1'b1)
            $fatal(1, "FAIL: queued transfer did not finish cleanly");
        pulse_rd(rx_tmp);
        if (charreceived !== 1'b0)
            $fatal(1, "FAIL: charreceived did not clear after final rd");
        checks = checks + 1;

        // 3. Send error detection + res_senderr clear + verify buffer was NOT overwritten.
        @(negedge clk);
        mode       = 2'b00;
        lsbfirst   = 1'b0;
        tx_bus     = 8'h00; // MSB = 0
        prescaller = 3'd1;
        #1; wr = 1'b1; #1; wr = 1'b0; #1; // fills input_buffer=0x00 -> buffempty=0
        tx_bus     = 8'hFF; // MSB = 1 (must be rejected!)
        #1; wr = 1'b1; #1; wr = 1'b0; #1; // write while !buffempty -> senderr=1
        if (senderr !== 1'b1)
            $fatal(1, "FAIL: senderr did not assert on write when buffer full");
        checks = checks + 1;

        res_senderr = 1'b1; #2; res_senderr = 1'b0; #1;
        if (senderr !== 1'b0)
            $fatal(1, "FAIL: senderr did not clear on res_senderr");
        checks = checks + 1;

        // First posedge clk loads input_buffer and drives MSB onto mosi (must be 0, not 1!).
        @(posedge clk);
        #1;
        if (mosi !== 1'b0)
            $fatal(1, "FAIL: rejected write overwrote input_buffer (mosi=%b expected=0)", mosi);
        checks = checks + 1;

        // Wait for pending transfer to finish.
        g2 = 0;
        while (ss == 1'b0 && g2 < 500) begin
            @(posedge clk);
            #1;
            g2 = g2 + 1;
        end
        if (charreceived)
            pulse_rd(rx_tmp);

        // 4. Send error cleared by reset (reset_clear_error).
        @(negedge clk);
        tx_bus = 8'hCC;
        #1; wr = 1'b1; #1; wr = 1'b0; #1;
        #1; wr = 1'b1; #1; wr = 1'b0; #1;
        if (senderr !== 1'b1)
            $fatal(1, "FAIL: second senderr did not assert");
        rst = 1'b1;
        @(posedge clk);
        #1;
        if (senderr !== 1'b0 || ss !== 1'b1 || buffempty !== 1'b1)
            $fatal(1, "FAIL: reset did not clear senderr and state");
        checks = checks + 1;

        $display("PASS: spi_master reference testbench (%0d checks)", checks);
        $finish;
    end

    initial begin
        #1000000;
        $fatal(1, "TIMEOUT: spi_master reference testbench");
    end

endmodule
