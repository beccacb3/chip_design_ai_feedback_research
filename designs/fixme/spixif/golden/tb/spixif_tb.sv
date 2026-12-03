`timescale 1ns/1ps

module spixif_tb;

    reg        Rst;
    reg        Clk;
    reg        LSB;
    reg  [1:0] Mode;
    reg  [2:0] Rate;
    reg        DAV;
    wire       FRE;
    reg  [8:0] TD;
    wire       FWE;
    wire [7:0] RD;
    wire       SS;
    wire       SCK;
    wire       MOSI;
    reg        MISO;

    integer checks = 0;

    // Independent cycle-accurate reference model.
    reg        r_Dir, r_SCK_Lvl, r_SCK_Inv, r_COS_SCK_Lvl;
    reg  [2:0] r_rRate;
    reg  [6:0] r_CE_Cntr;
    reg        r_Ld;
    reg  [7:0] r_OSR, r_ISR;
    reg        r_RdEn;
    reg  [2:0] r_BitCnt;
    reg        r_SS, r_SCK, r_FRE, r_FWE;

    SPIxIF dut (
        .Rst  (Rst),
        .Clk  (Clk),
        .LSB  (LSB),
        .Mode (Mode),
        .Rate (Rate),
        .DAV  (DAV),
        .FRE  (FRE),
        .TD   (TD),
        .FWE  (FWE),
        .RD   (RD),
        .SS   (SS),
        .SCK  (SCK),
        .MOSI (MOSI),
        .MISO (MISO)
    );

    initial Clk = 1'b0;
    always #5 Clk = ~Clk;

    task tick;
        reg        ce, ce_sck, rst_sck, ce_osr, ld_osr, ce_isr, ce_bc, rst_bc, tc_bc;
        reg        n_Dir, n_SCK_Lvl, n_SCK_Inv, n_COS, n_Ld, n_RdEn, n_SS, n_SCK, n_FRE, n_FWE;
        reg  [2:0] n_rRate, n_BitCnt;
        reg  [6:0] n_CE_Cntr;
        reg  [7:0] n_OSR, n_ISR;
        reg        exp_mosi;
        begin
            @(posedge Clk);
            // Compute combinational wires from pre-edge reference state.
            tc_bc   = ~(|r_BitCnt);
            ce      = r_Ld | (~(|r_CE_Cntr));
            ce_sck  = ce & r_SS;
            ce_osr  = ce_sck & (r_SCK_Inv ^ r_SCK);
            ce_isr  = ce_sck & (r_SCK_Inv ^ ~r_SCK);
            ld_osr  = r_Ld | (tc_bc & ce_osr);
            rst_sck = Rst | r_Ld | (r_COS_SCK_Lvl & ~r_SS) | (tc_bc & ce_osr & ~DAV);
            ce_bc   = ce_osr & r_SS;
            rst_bc  = Rst | r_Ld | (tc_bc & ce_osr);

            n_Dir         = Rst ? 1'b0 : (~r_SS ? LSB : r_Dir);
            n_SCK_Inv     = Rst ? 1'b0 : (~r_SS ? (^Mode) : r_SCK_Inv);
            n_SCK_Lvl     = Rst ? 1'b0 : (~r_SS ? Mode[0] : r_SCK_Lvl);
            n_COS         = Rst ? 1'b0 : (~r_SS ? (r_SCK_Lvl ^ Mode[0]) : 1'b0);
            n_rRate       = Rst ? 3'b111 : (~r_SS ? Rate : r_rRate);
            n_Ld          = Rst ? 1'b0 : (~r_SS ? (DAV & ~r_Ld) : (r_Ld ? 1'b0 : r_Ld));

            if (Rst)
                n_CE_Cntr = 7'h7F;
            else if (ce) begin
                case (r_rRate)
                    3'b000: n_CE_Cntr = 7'd0;
                    3'b001: n_CE_Cntr = 7'd1;
                    3'b010: n_CE_Cntr = 7'd3;
                    3'b011: n_CE_Cntr = 7'd7;
                    3'b100: n_CE_Cntr = 7'd15;
                    3'b101: n_CE_Cntr = 7'd31;
                    3'b110: n_CE_Cntr = 7'd63;
                    3'b111: n_CE_Cntr = 7'd127;
                endcase
            end else if (r_SS)
                n_CE_Cntr = r_CE_Cntr - 7'd1;
            else
                n_CE_Cntr = r_CE_Cntr;

            if (rst_sck)
                n_SCK = r_Ld ? r_SCK_Inv : r_SCK_Lvl;
            else if (ce_sck)
                n_SCK = ~r_SCK;
            else
                n_SCK = r_SCK;

            if (Rst)
                n_OSR = 8'h00;
            else if (ld_osr)
                n_OSR = TD[7:0];
            else if (ce_osr)
                n_OSR = r_Dir ? {r_SCK_Lvl, r_OSR[7:1]} : {r_OSR[6:0], r_SCK_Lvl};
            else
                n_OSR = r_OSR;

            if (Rst)
                n_ISR = 8'h00;
            else if (r_Ld)
                n_ISR = 8'h00;
            else if (ce_isr)
                n_ISR = r_Dir ? {MISO, r_ISR[7:1]} : {r_ISR[6:0], MISO};
            else
                n_ISR = r_ISR;

            if (rst_bc)
                n_BitCnt = 3'd7;
            else if (ce_bc)
                n_BitCnt = r_BitCnt - 3'd1;
            else
                n_BitCnt = r_BitCnt;

            n_SS   = Rst ? 1'b0 : (ld_osr ? DAV : r_SS);
            n_RdEn = Rst ? 1'b0 : (ld_osr ? (DAV ? TD[8] : 1'b0) : r_RdEn);
            n_FRE  = Rst ? 1'b0 : (r_Ld | (DAV & tc_bc & ce_osr));
            n_FWE  = Rst ? 1'b0 : (r_RdEn & tc_bc & ce_isr);

            #2; // Allow RTL #1 delays to settle.
            r_Dir         = n_Dir;
            r_SCK_Lvl     = n_SCK_Lvl;
            r_SCK_Inv     = n_SCK_Inv;
            r_COS_SCK_Lvl = n_COS;
            r_rRate       = n_rRate;
            r_Ld          = n_Ld;
            r_CE_Cntr     = n_CE_Cntr;
            r_SCK         = n_SCK;
            r_OSR         = n_OSR;
            r_ISR         = n_ISR;
            r_BitCnt      = n_BitCnt;
            r_SS          = n_SS;
            r_RdEn        = n_RdEn;
            r_FRE         = n_FRE;
            r_FWE         = n_FWE;

            exp_mosi = r_SS & (r_Dir ? r_OSR[0] : r_OSR[7]);

            if (SS !== r_SS)
                $fatal(1, "FAIL: SS expected=%b actual=%b", r_SS, SS);
            if (!Rst && SCK !== r_SCK)
                $fatal(1, "FAIL: SCK expected=%b actual=%b", r_SCK, SCK);
            if (MOSI !== exp_mosi)
                $fatal(1, "FAIL: MOSI expected=%b actual=%b", exp_mosi, MOSI);
            if (FRE !== r_FRE)
                $fatal(1, "FAIL: FRE expected=%b actual=%b", r_FRE, FRE);
            if (FWE !== r_FWE)
                $fatal(1, "FAIL: FWE expected=%b actual=%b", r_FWE, FWE);
            if (RD !== r_ISR)
                $fatal(1, "FAIL: RD expected=%h actual=%h", r_ISR, RD);

            checks = checks + 1;
        end
    endtask

    task run_single_byte;
        input       lsb_i;
        input [1:0] mode_i;
        input [2:0] rate_i;
        input [8:0] td_i;
        input [7:0] rx_byte;
        integer     rx_idx;
        integer     guard;
        reg         saw_fwe;
        reg   [7:0] captured_rd;
        begin
            // Configure while idle (SS == 0).
            @(negedge Clk);
            LSB  = lsb_i;
            Mode = mode_i;
            Rate = rate_i;
            DAV  = 1'b0;
            TD   = td_i;
            MISO = lsb_i ? rx_byte[0] : rx_byte[7];
            tick();
            tick(); // Ensure config captured cleanly.

            // Assert DAV to start transfer.
            @(negedge Clk);
            DAV = 1'b1;
            tick(); // Ld becomes 1.
            tick(); // OSR loaded, SS becomes 1, FRE pulses.

            // Deassert DAV before the next clock edge so transfer completes after 1 byte.
            DAV = 1'b0;

            rx_idx      = 0;
            saw_fwe     = 1'b0;
            captured_rd = 8'h00;
            guard       = 0;

            while (SS == 1'b1 && guard < 5000) begin
                @(negedge Clk);
                MISO = lsb_i ? rx_byte[rx_idx % 8] : rx_byte[7 - (rx_idx % 8)];
                tick();
                if (FWE) begin
                    saw_fwe     = 1'b1;
                    captured_rd = RD;
                end
                if (r_SS && ((r_Ld | (~(|r_CE_Cntr))) == 1'b0 || r_rRate == 3'b000))
                    rx_idx = rx_idx + 1;
                guard = guard + 1;
            end
            if (guard >= 5000)
                $fatal(1, "FAIL: transfer did not finish for rate=%0d mode=%0d", rate_i, mode_i);

            // Check one extra cycle for FWE if it asserts on the final edge.
            tick();
            if (FWE) begin
                saw_fwe     = 1'b1;
                captured_rd = RD;
            end
            if (td_i[8] && !saw_fwe)
                $fatal(1, "FAIL: expected FWE pulse when TD[8]=1");
            if (!td_i[8] && saw_fwe)
                $fatal(1, "FAIL: unexpected FWE pulse when TD[8]=0");
        end
    endtask

    integer r;
    integer guard2;

    initial begin
        Rst  = 1'b1;
        LSB  = 1'b0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV  = 1'b0;
        TD   = 9'h000;
        MISO = 1'b0;

        r_Dir = 0; r_SCK_Lvl = 0; r_SCK_Inv = 0; r_COS_SCK_Lvl = 0;
        r_rRate = 3'b111; r_CE_Cntr = 7'h7F; r_Ld = 0;
        r_OSR = 8'h00; r_ISR = 8'h00; r_RdEn = 0; r_BitCnt = 3'd7;
        r_SS = 0; r_SCK = 0; r_FRE = 0; r_FWE = 0;

        repeat (3) tick();
        @(negedge Clk);
        Rst = 1'b0;
        tick();

        // Exercise all 4 SPI modes, both LSB/MSB directions, and RdEn=1 / RdEn=0.
        run_single_byte(1'b0, 2'b00, 3'b000, 9'b1_1010_0101, 8'h5A);
        run_single_byte(1'b1, 2'b01, 3'b001, 9'b0_0101_1010, 8'hC3);
        run_single_byte(1'b0, 2'b10, 3'b010, 9'b1_0011_1100, 8'h96);
        run_single_byte(1'b1, 2'b11, 3'b011, 9'b0_1100_0011, 8'h3C);

        // Exercise remaining divider rates (4, 5, 6, 7) to cover all rate table entries.
        run_single_byte(1'b0, 2'b00, 3'b100, 9'b1_1001_0110, 8'hA5);
        run_single_byte(1'b1, 2'b01, 3'b101, 9'b1_0110_1001, 8'h55);
        run_single_byte(1'b0, 2'b10, 3'b110, 9'b0_1111_0000, 8'hAA);
        run_single_byte(1'b1, 2'b11, 3'b111, 9'b1_0000_1111, 8'hF0);

        // Back-to-back 2-byte transfer (DAV stays high across TC_BitCnt & CE_OSR).
        @(negedge Clk);
        LSB = 1'b0; Mode = 2'b00; Rate = 3'b000; DAV = 1'b0; TD = 9'b1_1010_1100; MISO = 1'b1;
        tick();
        tick();
        @(negedge Clk);
        DAV = 1'b1;
        tick();
        tick();
        // Hold DAV=1 until second FRE pulse (frame_complete_with_data), then drop DAV.
        guard2 = 0;
        while (guard2 < 40) begin
            @(negedge Clk);
            MISO = guard2[0];
            if (guard2 == 18) begin
                TD = 9'b0_0101_0011;
            end
            if (guard2 == 22)
                DAV = 1'b0;
            tick();
            guard2 = guard2 + 1;
        end
        while (SS == 1'b1)
            tick();
        tick();

        $display("PASS: spixif reference testbench (%0d checks)", checks);
        $finish;
    end

    initial begin
        #5000000;
        $fatal(1, "TIMEOUT: spixif reference testbench");
    end

endmodule
