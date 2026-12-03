`timescale 1ns/1ps

module wishbonearb_tb;

    reg        clk;
    reg        rst;
    reg  [7:0] addr0_i, data0_i;
    reg        stb0_i, we0_i, req0;
    wire       gnt0;

    reg  [7:0] addr1_i, data1_i;
    reg        stb1_i, we1_i, req1;
    wire       gnt1;

    reg  [7:0] addr2_i, data2_i;
    reg        stb2_i, we2_i, req2;
    wire       gnt2;

    wire [7:0] addr_o, data_o;
    wire       stb_o, we_o;

    integer checks = 0;

    localparam [2:0]
        S_REQ_0 = 3'b000,
        S_REQ_1 = 3'b001,
        S_REQ_2 = 3'b010,
        S_GNT_0 = 3'b011,
        S_GNT_1 = 3'b100,
        S_GNT_2 = 3'b101;

    reg [2:0] ref_st;
    reg [1:0] ref_mux;
    reg       ref_g0, ref_g1, ref_g2;

    wishboneArb dut (
        .clk     (clk),
        .rst     (rst),
        .addr0_i (addr0_i),
        .data0_i (data0_i),
        .stb0_i  (stb0_i),
        .we0_i   (we0_i),
        .req0    (req0),
        .gnt0    (gnt0),
        .addr1_i (addr1_i),
        .data1_i (data1_i),
        .stb1_i  (stb1_i),
        .we1_i   (we1_i),
        .req1    (req1),
        .gnt1    (gnt1),
        .addr2_i (addr2_i),
        .data2_i (data2_i),
        .stb2_i  (stb2_i),
        .we2_i   (we2_i),
        .req2    (req2),
        .gnt2    (gnt2),
        .addr_o  (addr_o),
        .data_o  (data_o),
        .stb_o   (stb_o),
        .we_o    (we_o)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task step;
        input rst_i;
        input r0, r1, r2;
        reg [7:0] exp_addr, exp_data;
        reg       exp_stb, exp_we;
        begin
            @(negedge clk);
            rst  = rst_i;
            req0 = r0;
            req1 = r1;
            req2 = r2;

            @(posedge clk);
            if (rst_i) begin
                ref_g0  = 1'b0;
                ref_g1  = 1'b0;
                ref_g2  = 1'b0;
                ref_mux = 2'b00;
                ref_st  = S_REQ_0;
            end else begin
                case (ref_st)
                    S_REQ_0: ref_st = r0 ? S_GNT_0 : S_REQ_1;
                    S_REQ_1: ref_st = r1 ? S_GNT_1 : S_REQ_2;
                    S_REQ_2: ref_st = r2 ? S_GNT_2 : S_REQ_0;
                    S_GNT_0: begin
                        ref_g0  = 1'b1;
                        ref_mux = 2'b00;
                        if (!r0) begin
                            ref_st = S_REQ_1;
                            ref_g0 = 1'b0;
                        end
                    end
                    S_GNT_1: begin
                        ref_g1  = 1'b1;
                        ref_mux = 2'b01;
                        if (!r1) begin
                            ref_st = S_REQ_2;
                            ref_g1 = 1'b0;
                        end
                    end
                    S_GNT_2: begin
                        ref_g2  = 1'b1;
                        ref_mux = 2'b10;
                        if (!r2) begin
                            ref_st = S_REQ_0;
                            ref_g2 = 1'b0;
                        end
                    end
                endcase
            end

            #1;
            case (ref_mux)
                2'b00: begin exp_addr = addr0_i; exp_data = data0_i; exp_stb = stb0_i; exp_we = we0_i; end
                2'b01: begin exp_addr = addr1_i; exp_data = data1_i; exp_stb = stb1_i; exp_we = we1_i; end
                2'b10: begin exp_addr = addr2_i; exp_data = data2_i; exp_stb = stb2_i; exp_we = we2_i; end
                default: begin exp_addr = addr0_i; exp_data = data0_i; exp_stb = stb0_i; exp_we = we0_i; end
            endcase

            if ({gnt2, gnt1, gnt0} !== {ref_g2, ref_g1, ref_g0})
                $fatal(1, "FAIL: grants expected=%b actual=%b (st=%b)",
                       {ref_g2, ref_g1, ref_g0}, {gnt2, gnt1, gnt0}, ref_st);
            if ((gnt0 + gnt1 + gnt2) > 1)
                $fatal(1, "FAIL: mutual exclusion violated gnt=%b", {gnt2, gnt1, gnt0});
            if (addr_o !== exp_addr || data_o !== exp_data || stb_o !== exp_stb || we_o !== exp_we)
                $fatal(1, "FAIL: mux mismatch mux=%b addr=%h/%h data=%h/%h stb=%b/%b we=%b/%b",
                       ref_mux, addr_o, exp_addr, data_o, exp_data, stb_o, exp_stb, we_o, exp_we);

            checks = checks + 1;
        end
    endtask

    initial begin
        rst     = 1'b1;
        req0    = 1'b0; req1 = 1'b0; req2 = 1'b0;
        addr0_i = 8'h10; data0_i = 8'hA0; stb0_i = 1'b1; we0_i = 1'b1;
        addr1_i = 8'h20; data1_i = 8'hB1; stb1_i = 1'b1; we1_i = 1'b1;
        addr2_i = 8'h30; data2_i = 8'hC2; stb2_i = 1'b1; we2_i = 1'b1;

        ref_st  = S_REQ_0;
        ref_mux = 2'b00;
        ref_g0  = 1'b0; ref_g1 = 1'b0; ref_g2 = 1'b0;

        // Reset with no requests and with all master requests asserted.
        step(1, 0, 0, 0);
        step(1, 1, 1, 1);

        // Idle round-robin spin (REQ_0 -> REQ_1 -> REQ_2 -> REQ_0) with no requests.
        step(0, 0, 0, 0);
        step(0, 0, 0, 0);
        step(0, 0, 0, 0);

        // Contention test: all 3 masters request simultaneously, serve M0 -> M1 -> M2 in round-robin.
        // M0 granted in REQ_0 -> GNT_0, holds under contention, then releases.
        step(0, 1, 1, 1); // REQ_0 -> GNT_0 (gnt0=0 -> acquisition)
        step(0, 1, 1, 1); // GNT_0 asserts gnt0=1, muxSel=0
        step(0, 1, 1, 1); // retention under contention (req1=1)
        stb0_i = 1'b0; we0_i = 1'b0;
        step(0, 1, 1, 1); // check live mux updates on M0
        stb0_i = 1'b1; we0_i = 1'b1;
        step(0, 0, 1, 1); // release M0 -> REQ_1, gnt0=0

        // M1 granted in REQ_1 -> GNT_1, holds under contention (req2=1), then releases.
        step(0, 0, 1, 1); // REQ_1 -> GNT_1 (acquisition)
        step(0, 0, 1, 1); // GNT_1 asserts gnt1=1, muxSel=1
        step(0, 1, 1, 1); // retention under contention (req2=1)
        stb1_i = 1'b0; we1_i = 1'b0;
        step(0, 1, 1, 1);
        stb1_i = 1'b1; we1_i = 1'b1;
        step(0, 1, 0, 1); // release M1 -> REQ_2, gnt1=0

        // M2 granted in REQ_2 -> GNT_2, holds under contention (req0=1), then releases.
        step(0, 1, 0, 1); // REQ_2 -> GNT_2 (acquisition)
        step(0, 1, 0, 1); // GNT_2 asserts gnt2=1, muxSel=2
        step(0, 1, 0, 1); // retention under contention (req0=1)
        stb2_i = 1'b0; we2_i = 1'b0;
        step(0, 1, 0, 1);
        stb2_i = 1'b1; we2_i = 1'b1;
        step(0, 1, 0, 0); // release M2 -> REQ_0, gnt2=0

        // Immediate single-cycle request/drop on M0 and reset while granted.
        step(0, 1, 0, 0); // REQ_0 -> GNT_0
        step(0, 1, 0, 0); // gnt0=1
        step(1, 1, 0, 0); // reset clears gnt0 and returns to REQ_0

        $display("PASS: wishbonearb reference testbench (%0d checks)", checks);
        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "TIMEOUT: wishbonearb reference testbench");
    end

endmodule
