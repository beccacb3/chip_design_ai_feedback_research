module tb_REQ_WB_TRANSACTION_PROGRESS;

    // Parameters
    localparam C_AXI_ID_WIDTH = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW = 26;

    // DUT signals
    reg i_axi_clk;
    reg i_axi_reset_n;
    wire o_axi_awready;
    reg [C_AXI_ID_WIDTH-1:0] i_axi_awid;
    reg [C_AXI_ADDR_WIDTH-1:0] i_axi_awaddr;
    reg [7:0] i_axi_awlen;
    reg [2:0] i_axi_awsize;
    reg [1:0] i_axi_awburst;
    reg [0:0] i_axi_awlock;
    reg [3:0] i_axi_awcache;
    reg [2:0] i_axi_awprot;
    reg [3:0] i_axi_awqos;
    reg i_axi_awvalid;
    wire o_axi_wready;
    reg [C_AXI_DATA_WIDTH-1:0] i_axi_wdata;
    reg [C_AXI_DATA_WIDTH/8-1:0] i_axi_wstrb;
    reg i_axi_wlast;
    reg i_axi_wvalid;
    wire [C_AXI_ID_WIDTH-1:0] o_axi_bid;
    wire [1:0] o_axi_bresp;
    wire o_axi_bvalid;
    reg i_axi_bready;
    reg o_wb_cyc;
    reg o_wb_stb;
    wire [AW-1:0] o_wb_addr;
    wire [C_AXI_DATA_WIDTH-1:0] o_wb_data;
    wire [C_AXI_DATA_WIDTH/8-1:0] o_wb_sel;
    reg i_wb_ack;
    reg i_wb_stall;
    reg i_wb_err;

    // Instantiate the DUT
    aximwr2wbsp #(
        .C_AXI_ID_WIDTH(C_AXI_ID_WIDTH),
        .C_AXI_DATA_WIDTH(C_AXI_DATA_WIDTH),
        .C_AXI_ADDR_WIDTH(C_AXI_ADDR_WIDTH),
        .AW(AW)
    ) dut (
        .i_axi_clk(i_axi_clk),
        .i_axi_reset_n(i_axi_reset_n),
        .o_axi_awready(o_axi_awready),
        .i_axi_awid(i_axi_awid),
        .i_axi_awaddr(i_axi_awaddr),
        .i_axi_awlen(i_axi_awlen),
        .i_axi_awsize(i_axi_awsize),
        .i_axi_awburst(i_axi_awburst),
        .i_axi_awlock(i_axi_awlock),
        .i_axi_awcache(i_axi_awcache),
        .i_axi_awprot(i_axi_awprot),
        .i_axi_awqos(i_axi_awqos),
        .i_axi_awvalid(i_axi_awvalid),
        .o_axi_wready(o_axi_wready),
        .i_axi_wdata(i_axi_wdata),
        .i_axi_wstrb(i_axi_wstrb),
        .i_axi_wlast(i_axi_wlast),
        .i_axi_wvalid(i_axi_wvalid),
        .o_axi_bid(o_axi_bid),
        .o_axi_bresp(o_axi_bresp),
        .o_axi_bvalid(o_axi_bvalid),
        .i_axi_bready(i_axi_bready),
        .o_wb_cyc(o_wb_cyc),
        .o_wb_stb(o_wb_stb),
        .o_wb_addr(o_wb_addr),
        .o_wb_data(o_wb_data),
        .o_wb_sel(o_wb_sel),
        .i_wb_ack(i_wb_ack),
        .i_wb_stall(i_wb_stall),
        .i_wb_err(i_wb_err)
    );

    // Clock generation
    initial begin
        i_axi_clk = 0;
        forever #5 i_axi_clk = ~i_axi_clk; // 10 time units clock period
    end

    // Reset procedure
    initial begin
        i_axi_reset_n = 0;
        #15;
        i_axi_reset_n = 1;
    end

    // Test procedure
    initial begin
        // Initialize signals
        i_axi_awid = 0;
        i_axi_awaddr = 0;
        i_axi_awlen = 0;
        i_axi_awsize = 0;
        i_axi_awburst = 0;
        i_axi_awlock = 0;
        i_axi_awcache = 0;
        i_axi_awprot = 0;
        i_axi_awqos = 0;
        i_axi_awvalid = 0;
        i_axi_wdata = 0;
        i_axi_wstrb = 0;
        i_axi_wlast = 0;
        i_axi_wvalid = 0;
        i_axi_bready = 0;
        o_wb_cyc = 0;
        o_wb_stb = 0;
        i_wb_ack = 0;
        i_wb_stall = 0;
        i_wb_err = 0;

        // Test scenario 1: wb_ack_received
        @(posedge i_axi_clk);
        i_axi_awvalid = 1;
        i_axi_awid = 6'b000001;
        i_axi_awaddr = 28'h00000000;
        i_axi_awlen = 8'h01;
        i_axi_awsize = 3'b010; // 4 bytes
        i_axi_awburst = 2'b01; // INCR
        @(posedge i_axi_clk);
        i_axi_wvalid = 1;
        i_axi_wdata = 32'hDEADBEEF;
        i_axi_wstrb = 4'b1111;
        i_axi_wlast = 1;
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        i_wb_ack = 1; // Simulate Wishbone ack
        @(posedge i_axi_clk);
        if (dut.fifo_torso != 1) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] torso pointer did not advance after ack");

        // Test scenario 2: wb_stall_active
        @(posedge i_axi_clk);
        i_axi_awvalid = 1;
        i_axi_awid = 6'b000010;
        i_axi_awaddr = 28'h00000004;
        i_axi_awlen = 8'h01;
        i_axi_awsize = 3'b010; // 4 bytes
        i_axi_awburst = 2'b01; // INCR
        @(posedge i_axi_clk);
        i_axi_wvalid = 1;
        i_axi_wdata = 32'hBAADF00D;
        i_axi_wstrb = 4'b1111;
        i_axi_wlast = 1;
        @(posedge i_axi_clk);
        i_wb_stall = 1; // Simulate stall
        @(posedge i_axi_clk);
        if (dut.fifo_neck != 0) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] neck pointer advanced during stall");

        // Test scenario 3: wb_no_stall
        @(posedge i_axi_clk);
        i_wb_stall = 0; // Release stall
        i_wb_ack = 1; // Simulate ack
        @(posedge i_axi_clk);
        if (dut.fifo_neck != 1) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] neck pointer did not advance after ack with no stall");

        // Test scenario 4: wb_cycle_end
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        @(posedge i_axi_clk);
        if (o_wb_cyc) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] cycle should be deasserted after neck catches torso");

        // Test scenario 5: wb_ack_after_strobe
        @(posedge i_axi_clk);
        i_axi_awvalid = 1;
        i_axi_awid = 6'b000011;
        i_axi_awaddr = 28'h00000008;
        i_axi_awlen = 8'h01;
        i_axi_awsize = 3'b010; // 4 bytes
        i_axi_awburst = 2'b01; // INCR
        @(posedge i_axi_clk);
        i_axi_wvalid = 1;
        i_axi_wdata = 32'hCAFEBABE;
        i_axi_wstrb = 4'b1111;
        i_axi_wlast = 1;
        @(posedge i_axi_clk);
        i_axi_bready = 1;
        i_wb_ack = 1; // Simulate ack after strobe
        @(posedge i_axi_clk);
        if (dut.fifo_torso != 2) $fatal(1, "FAIL: [REQ_WB_TRANSACTION_PROGRESS] torso pointer did not advance after ack received after strobe");

        // End of tests
        $display("PASS: [REQ_WB_TRANSACTION_PROGRESS]");
        $finish;
    end

endmodule
