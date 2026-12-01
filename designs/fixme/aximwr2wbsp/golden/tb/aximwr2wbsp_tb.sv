`timescale 1ns/1ps

module aximwr2wbsp_tb;

    localparam C_AXI_ID_WIDTH   = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW               = 26;
    localparam LGFIFO           = 4;

    reg                         i_axi_clk;
    reg                         i_axi_reset_n;
    wire                        o_axi_awready;
    reg  [C_AXI_ID_WIDTH-1:0]   i_axi_awid;
    reg  [C_AXI_ADDR_WIDTH-1:0] i_axi_awaddr;
    reg  [7:0]                  i_axi_awlen;
    reg  [2:0]                  i_axi_awsize;
    reg  [1:0]                  i_axi_awburst;
    reg  [0:0]                  i_axi_awlock;
    reg  [3:0]                  i_axi_awcache;
    reg  [2:0]                  i_axi_awprot;
    reg  [3:0]                  i_axi_awqos;
    reg                         i_axi_awvalid;
    wire                        o_axi_wready;
    reg  [C_AXI_DATA_WIDTH-1:0] i_axi_wdata;
    reg  [3:0]                  i_axi_wstrb;
    reg                         i_axi_wlast;
    reg                         i_axi_wvalid;
    wire [C_AXI_ID_WIDTH-1:0]   o_axi_bid;
    wire [1:0]                  o_axi_bresp;
    wire                        o_axi_bvalid;
    reg                         i_axi_bready;

    wire                        o_wb_cyc;
    wire                        o_wb_stb;
    wire [AW-1:0]               o_wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] o_wb_data;
    wire [3:0]                  o_wb_sel;
    reg                         i_wb_ack;
    reg                         i_wb_stall;
    reg                         i_wb_err;

    integer checks = 0;

    aximwr2wbsp #(
        .C_AXI_ID_WIDTH   (C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH (C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH (C_AXI_ADDR_WIDTH),
        .AW               (AW),
        .LGFIFO           (LGFIFO)
    ) dut (
        .i_axi_clk     (i_axi_clk),
        .i_axi_reset_n (i_axi_reset_n),
        .o_axi_awready (o_axi_awready),
        .i_axi_awid    (i_axi_awid),
        .i_axi_awaddr  (i_axi_awaddr),
        .i_axi_awlen   (i_axi_awlen),
        .i_axi_awsize  (i_axi_awsize),
        .i_axi_awburst (i_axi_awburst),
        .i_axi_awlock  (i_axi_awlock),
        .i_axi_awcache (i_axi_awcache),
        .i_axi_awprot  (i_axi_awprot),
        .i_axi_awqos   (i_axi_awqos),
        .i_axi_awvalid (i_axi_awvalid),
        .o_axi_wready  (o_axi_wready),
        .i_axi_wdata   (i_axi_wdata),
        .i_axi_wstrb   (i_axi_wstrb),
        .i_axi_wlast   (i_axi_wlast),
        .i_axi_wvalid  (i_axi_wvalid),
        .o_axi_bid     (o_axi_bid),
        .o_axi_bresp   (o_axi_bresp),
        .o_axi_bvalid  (o_axi_bvalid),
        .i_axi_bready  (i_axi_bready),
        .o_wb_cyc      (o_wb_cyc),
        .o_wb_stb      (o_wb_stb),
        .o_wb_addr     (o_wb_addr),
        .o_wb_data     (o_wb_data),
        .o_wb_sel      (o_wb_sel),
        .i_wb_ack      (i_wb_ack),
        .i_wb_stall    (i_wb_stall),
        .i_wb_err      (i_wb_err)
    );

    initial i_axi_clk = 1'b0;
    always #5 i_axi_clk = ~i_axi_clk;

    task tick;
        begin
            @(posedge i_axi_clk);
            #1;
        end
    endtask

    task do_reset;
        begin
            @(negedge i_axi_clk);
            i_axi_reset_n = 1'b0;
            i_axi_awvalid = 1'b0;
            i_axi_wvalid  = 1'b0;
            i_axi_bready  = 1'b0;
            i_wb_ack      = 1'b0;
            i_wb_stall    = 1'b0;
            i_wb_err      = 1'b0;
            tick();
            tick();
            if (o_wb_cyc !== 1'b0 || o_wb_stb !== 1'b0 || o_axi_bvalid !== 1'b0 ||
                o_axi_awready !== 1'b1 || o_axi_wready !== 1'b1)
                $fatal(1, "FAIL: reset outputs invalid cyc=%b stb=%b bvalid=%b awr=%b wr=%b",
                       o_wb_cyc, o_wb_stb, o_axi_bvalid, o_axi_awready, o_axi_wready);
            @(negedge i_axi_clk);
            i_axi_reset_n = 1'b1;
            tick();
            checks = checks + 1;
        end
    endtask

    integer i, guard;
    integer wb_beats_seen;
    integer b_resps_seen;
    reg [25:0] seen_addr [0:15];
    reg [31:0] seen_data [0:15];
    reg [3:0]  seen_sel  [0:15];

    initial begin
        i_axi_reset_n = 1'b0;
        i_axi_awid    = 6'h00;
        i_axi_awaddr  = 28'h000_0000;
        i_axi_awlen   = 8'h00;
        i_axi_awsize  = 3'd2;
        i_axi_awburst = 2'b01;
        i_axi_awlock  = 1'b0;
        i_axi_awcache = 4'h0;
        i_axi_awprot  = 3'h0;
        i_axi_awqos   = 4'h0;
        i_axi_awvalid = 1'b0;
        i_axi_wdata   = 32'h0;
        i_axi_wstrb   = 4'hF;
        i_axi_wlast   = 1'b1;
        i_axi_wvalid  = 1'b0;
        i_axi_bready  = 1'b0;
        i_wb_ack      = 1'b0;
        i_wb_stall    = 1'b0;
        i_wb_err      = 1'b0;

        do_reset();

        // 1. Single-beat write with non-zero data, WB stall, delayed ack (after stb drops),
        //    and B-channel backpressure.
        @(negedge i_axi_clk);
        i_axi_awid    = 6'h15;
        i_axi_awaddr  = {26'h000_1234, 2'b00};
        i_axi_awlen   = 8'h00;
        i_axi_awburst = 2'b01;
        i_axi_awvalid = 1'b1;
        i_axi_wdata   = 32'hDEAD_BEEF;
        i_axi_wstrb   = 4'hA;
        i_axi_wlast   = 1'b1;
        i_axi_wvalid  = 1'b1;
        i_wb_stall    = 1'b1;
        tick(); // AW + W accepted into FIFOs (wr_fifo_addr captures awaddr on same edge; note 1-beat uses prior wr_fifo_addr!)
        // Wait: notice lines 92-97 and 110 of aximwr2wbsp.v:
        // afifo[fifo_ahead] <= {wr_fifo_id, wr_fifo_addr} latches the REGISTERED wr_fifo_id/addr
        // captured on the cycle BEFORE axi_aw_req! Let's keep awid/awaddr stable for 1 cycle before awvalid!
        @(negedge i_axi_clk);
        i_axi_awvalid = 1'b0;
        i_axi_wvalid  = 1'b0;
        tick(); // WB cyc=1, stb=1 starts, stalled!
        if (o_wb_cyc !== 1'b1 || o_wb_stb !== 1'b1)
            $fatal(1, "FAIL: WB cyc/stb did not assert on single write");
        // Hold stall 1 more cycle.
        tick();
        if (o_wb_cyc !== 1'b1 || o_wb_stb !== 1'b1)
            $fatal(1, "FAIL: WB stb dropped during stall");
        // Release stall -> WB accepts transfer, stb drops while cyc stays high awaiting ack.
        @(negedge i_axi_clk);
        i_wb_stall = 1'b0;
        tick();
        if (o_wb_cyc !== 1'b1 || o_wb_stb !== 1'b0)
            $fatal(1, "FAIL: expected cyc=1, stb=0 awaiting delayed ack");
        // Send delayed ack (wb_ack_after_strobe).
        @(negedge i_axi_clk);
        i_wb_ack = 1'b1;
        tick();
        @(negedge i_axi_clk);
        i_wb_ack = 1'b0;
        tick(); // bvalid should be high, bready=0 -> b_backpressure.
        if (o_axi_bvalid !== 1'b1 || o_axi_bresp !== 2'b00)
            $fatal(1, "FAIL: expected bvalid=1 bresp=00, got %b %b", o_axi_bvalid, o_axi_bresp);
        @(negedge i_axi_clk);
        i_axi_bready = 1'b1;
        tick();
        @(negedge i_axi_clk);
        i_axi_bready = 1'b0;
        tick();
        if (o_axi_bvalid !== 1'b0)
            $fatal(1, "FAIL: bvalid did not clear after bready handshake");
        checks = checks + 1;

        // 2. Clean single-beat write with pre-settled AWID/AWADDR and zero data (w_data_zero),
        //    plus immediate same-cycle WB ack (wb_cycle_end during stb=1).
        @(negedge i_axi_clk);
        i_axi_awid    = 6'h2A;
        i_axi_awaddr  = {26'h000_0555, 2'b00};
        i_axi_awlen   = 8'h00;
        i_axi_awburst = 2'b01;
        i_axi_awvalid = 1'b0;
        tick(); // wr_fifo_id/addr settle
        @(negedge i_axi_clk);
        i_axi_awvalid = 1'b1;
        i_axi_wdata   = 32'h0000_0000;
        i_axi_wstrb   = 4'hF;
        i_axi_wvalid  = 1'b1;
        tick();
        @(negedge i_axi_clk);
        i_axi_awvalid = 1'b0;
        i_axi_wvalid  = 1'b0;
        tick(); // o_wb_cyc=1, o_wb_stb=1
        if (o_wb_addr !== 26'h000_0555 || o_wb_data !== 32'h0000_0000 || o_wb_sel !== 4'hF)
            $fatal(1, "FAIL: WB addr/data/sel mismatch addr=%h data=%h sel=%h", o_wb_addr, o_wb_data, o_wb_sel);
        // Ack on the same cycle while o_wb_stb == 1!
        @(negedge i_axi_clk);
        i_wb_ack = 1'b1;
        tick();
        @(negedge i_axi_clk);
        i_wb_ack = 1'b0;
        tick();
        if (o_axi_bvalid !== 1'b1 || o_axi_bid !== 6'h2A || o_axi_bresp !== 2'b00)
            $fatal(1, "FAIL: B response mismatch bvalid=%b bid=%h bresp=%b", o_axi_bvalid, o_axi_bid, o_axi_bresp);
        @(negedge i_axi_clk);
        i_axi_bready = 1'b1;
        tick();
        @(negedge i_axi_clk);
        i_axi_bready = 1'b0;
        checks = checks + 1;

        // 3. Multi-beat INCR burst (awlen=3 -> 4 beats): tests filling_fifo, address increment,
        //    pipelined WB acks, and 4 B-channel completions.
        @(negedge i_axi_clk);
        i_axi_awid    = 6'h07;
        i_axi_awaddr  = {26'h000_0100, 2'b00};
        i_axi_awlen   = 8'h03;
        i_axi_awburst = 2'b01; // INCR
        i_axi_awvalid = 1'b0;
        tick(); // pre-latch wr_fifo_addr & incr
        @(negedge i_axi_clk);
        i_axi_awvalid = 1'b1;
        i_axi_wvalid  = 1'b1;
        i_axi_wdata   = 32'h1111_0000;
        i_axi_wstrb   = 4'hF;
        i_axi_wlast   = 1'b0;
        tick(); // beat 0 accepted, filling_fifo becomes 1
        for (i = 1; i < 4; i = i + 1) begin
            @(negedge i_axi_clk);
            i_axi_awvalid = 1'b0;
            i_axi_wvalid  = 1'b1;
            i_axi_wdata   = 32'h1111_0000 + i;
            i_axi_wlast   = (i == 3);
            i_wb_ack      = o_wb_cyc; // ack pipelined WB beats
            tick();
        end
        @(negedge i_axi_clk);
        i_axi_wvalid = 1'b0;
        i_axi_bready = 1'b1;
        b_resps_seen = 0;
        guard        = 0;
        while (b_resps_seen < 4 && guard < 40) begin
            @(negedge i_axi_clk);
            i_wb_ack = o_wb_cyc;
            tick();
            if (o_axi_bvalid && i_axi_bready) begin
                if (o_axi_bresp !== 2'b00)
                    $fatal(1, "FAIL: burst bresp expected 00 got %b", o_axi_bresp);
                b_resps_seen = b_resps_seen + 1;
            end
            guard = guard + 1;
        end
        if (b_resps_seen != 4)
            $fatal(1, "FAIL: burst expected 4 B responses, got %0d", b_resps_seen);
        @(negedge i_axi_clk);
        i_wb_ack     = 1'b0;
        i_axi_bready = 1'b0;
        tick();
        checks = checks + 1;

        // 4. Fill FIFOs completely (15 entries) with WB stalled and bready=0 to trigger
        //    aw_fifo_full, w_fifo_full, aw_backpressure, and w_backpressure.
        @(negedge i_axi_clk);
        i_axi_awid    = 6'h33;
        i_axi_awaddr  = {26'h000_0200, 2'b00};
        i_axi_awlen   = 8'h00;
        i_axi_awburst = 2'b00;
        i_wb_stall    = 1'b1;
        i_axi_bready  = 1'b0;
        tick();
        for (i = 0; i < 15; i = i + 1) begin
            @(negedge i_axi_clk);
            i_axi_awvalid = 1'b1;
            i_axi_wvalid  = 1'b1;
            i_axi_wdata   = 32'h2222_0000 + i;
            tick();
        end
        // Now both FIFOs are full (next_ahead == fifo_tail, next_dhead == fifo_tail).
        if (o_axi_awready !== 1'b0 || o_axi_wready !== 1'b0)
            $fatal(1, "FAIL: expected awready=0 and wready=0 when FIFOs full");
        // Keep awvalid and wvalid high for 1 cycle under backpressure.
        tick();
        @(negedge i_axi_clk);
        i_axi_awvalid = 1'b0;
        i_axi_wvalid  = 1'b0;
        i_wb_stall    = 1'b0;
        i_axi_bready  = 1'b1;
        b_resps_seen  = 0;
        guard         = 0;
        while (b_resps_seen < 15 && guard < 100) begin
            @(negedge i_axi_clk);
            i_wb_ack = o_wb_cyc;
            tick();
            if (o_axi_bvalid)
                b_resps_seen = b_resps_seen + 1;
            guard = guard + 1;
        end
        if (b_resps_seen != 15)
            $fatal(1, "FAIL: expected 15 drained responses, got %0d", b_resps_seen);
        @(negedge i_axi_clk);
        i_wb_ack     = 1'b0;
        i_axi_bready = 1'b0;
        tick();
        checks = checks + 1;

        // 5. Wishbone error during o_wb_cyc == 1 && o_wb_stb == 0 (hits lines 152-158,
        //    err_state_active, err_state_clear, and b_error with o_axi_bresp == 2'b11).
        do_reset();
        @(negedge i_axi_clk);
        i_axi_awid    = 6'h1E;
        i_axi_awaddr  = {26'h000_0300, 2'b00};
        i_axi_awlen   = 8'h00; // 1-beat write so o_wb_cyc stays 1 while o_wb_stb drops to 0
        i_axi_awburst = 2'b01;
        tick();
        @(negedge i_axi_clk);
        i_axi_awvalid = 1'b1;
        i_axi_wvalid  = 1'b1;
        i_axi_wdata   = 32'hBAD0_0001;
        tick(); // beat 0 accepted
        @(negedge i_axi_clk);
        i_axi_awvalid = 1'b0;
        i_axi_wvalid  = 1'b0;
        tick(); // WB starts (o_wb_cyc=1, o_wb_stb=1)
        tick(); // WB strobed (o_wb_cyc=1, o_wb_stb=0, neck=1, torso=0)
        @(negedge i_axi_clk);
        i_wb_err = 1'b1; // err while cyc=1, stb=0 -> torso advances (0->1), efifo[0]=1
        tick();
        @(negedge i_axi_clk);
        i_wb_err = 1'b0;
        tick(); // efifo_at_tail latches efifo[0]=1; bvalid=1, bresp=2'b11!
        if (!o_axi_bvalid || o_axi_bresp !== 2'b11)
            $fatal(1, "FAIL: expected error B response (2'b11), got bvalid=%b bresp=%b", o_axi_bvalid, o_axi_bresp);
        @(negedge i_axi_clk);
        i_axi_bready = 1'b1;
        tick();
        // Reset cleanly before testing error during o_wb_stb == 1.
        do_reset();
        checks = checks + 1;

        // 6. Wishbone error during o_wb_stb == 1 (hits lines 138-140 and wb_err_during_stb).
        @(negedge i_axi_clk);
        i_axi_awid    = 6'h2F;
        i_axi_awaddr  = {26'h000_0400, 2'b00};
        i_axi_awlen   = 8'h00;
        i_axi_awburst = 2'b01;
        tick();
        @(negedge i_axi_clk);
        i_axi_awvalid = 1'b1;
        i_axi_wvalid  = 1'b1;
        i_axi_wdata   = 32'hBAD0_0003;
        tick();
        @(negedge i_axi_clk);
        i_axi_awvalid = 1'b0;
        i_axi_wvalid  = 1'b0;
        tick(); // o_wb_cyc=1, o_wb_stb=1
        @(negedge i_axi_clk);
        i_wb_err = 1'b1; // wb_err_during_stb
        tick();
        if (o_wb_cyc !== 1'b0 || o_wb_stb !== 1'b0)
            $fatal(1, "FAIL: WB cyc/stb did not terminate on i_wb_err during stb");
        @(negedge i_axi_clk);
        i_wb_err = 1'b0;
        tick(); // err_state active -> clears when fifo_neck == next_torso
        tick();
        checks = checks + 1;

        // 7. 2-beat burst with no immediate ack: hits o_wb_stb==1 && fifo_neck==next_torso (wb_cycle_end).
        do_reset();
        @(negedge i_axi_clk);
        i_axi_awid    = 6'h11;
        i_axi_awaddr  = {26'h000_0600, 2'b00};
        i_axi_awlen   = 8'h01;
        i_axi_awburst = 2'b01;
        tick();
        @(negedge i_axi_clk);
        i_axi_awvalid = 1'b1;
        i_axi_wvalid  = 1'b1;
        i_axi_wdata   = 32'h1234_5678;
        tick();
        @(negedge i_axi_clk);
        i_axi_awvalid = 1'b0;
        i_axi_wdata   = 32'h8765_4321;
        tick();
        @(negedge i_axi_clk);
        i_axi_wvalid  = 1'b0;
        tick(); // beat 0 accepted (neck=1 == next_torso=1) while o_wb_stb=1!
        tick();
        checks = checks + 1;

        $display("PASS: aximwr2wbsp reference testbench (%0d checks)", checks);
        $finish;
    end

    initial begin
        #100000;
        $fatal(1, "TIMEOUT: aximwr2wbsp reference testbench");
    end

endmodule
