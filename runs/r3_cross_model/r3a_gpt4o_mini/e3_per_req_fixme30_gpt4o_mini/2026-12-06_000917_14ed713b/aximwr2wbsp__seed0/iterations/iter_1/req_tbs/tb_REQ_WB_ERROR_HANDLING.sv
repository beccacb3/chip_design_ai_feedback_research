module tb_REQ_WB_ERROR_HANDLING;

    // Parameters
    localparam C_AXI_ID_WIDTH = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW = 26;

    // DUT Signals
    reg i_axi_clk;
    reg i_axi_reset_n;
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
    reg [C_AXI_DATA_WIDTH-1:0] i_axi_wdata;
    reg [C_AXI_DATA_WIDTH/8-1:0] i_axi_wstrb;
    reg i_axi_wlast;
    reg i_axi_wvalid;
    reg i_axi_bready;

    wire o_axi_awready;
    wire o_axi_wready;
    wire [C_AXI_ID_WIDTH-1:0] o_axi_bid;
    wire [1:0] o_axi_bresp;
    wire o_axi_bvalid;
    wire o_wb_cyc;
    wire o_wb_stb;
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
        forever #5 i_axi_clk = ~i_axi_clk; // 100MHz clock
    end

    // Reset procedure
    initial begin
        i_axi_reset_n = 0;
        #20;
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
        i_wb_ack = 0;
        i_wb_stall = 0;
        i_wb_err = 0;

        // Test case: wb_err_during_stb
        @(posedge i_axi_clk);
        i_axi_awvalid = 1;
        i_axi_awid = 6'b000001;
        i_axi_awaddr = 28'h00000000;
        i_axi_awlen = 8'h01;
        i_axi_awsize = 3'b010; // 4 bytes
        i_axi_awburst = 2'b00; // FIXED
        @(posedge o_axi_awready);
        i_axi_wvalid = 1;
        i_axi_wdata = 32'hDEADBEEF;
        i_axi_wstrb = 4'b1111;
        i_axi_wlast = 1;
        @(posedge o_axi_wready);
        i_wb_cyc = 1; // Start Wishbone cycle
        i_wb_stb = 1; // Start Wishbone strobe
        i_wb_err = 1; // Simulate error during strobe
        @(posedge o_wb_stb);
        if (o_wb_cyc !== 1 || o_wb_stb !== 1) begin
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb failed");
        end
        @(posedge i_wb_err);
        if (o_wb_cyc !== 0 || o_wb_stb !== 0) begin
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb did not terminate cycle");
        end

        // Test case: wb_err_during_cycle
        @(posedge i_axi_clk);
        i_axi_awvalid = 1;
        i_axi_awid = 6'b000010;
        i_axi_awaddr = 28'h00000004;
        i_axi_awlen = 8'h01;
        i_axi_awsize = 3'b010; // 4 bytes
        i_axi_awburst = 2'b00; // FIXED
        @(posedge o_axi_awready);
        i_axi_wvalid = 1;
        i_axi_wdata = 32'hCAFEBABE;
        i_axi_wstrb = 4'b1111;
        i_axi_wlast = 1;
        @(posedge o_axi_wready);
        i_wb_cyc = 1; // Start Wishbone cycle
        i_wb_stb = 1; // Start Wishbone strobe
        i_wb_err = 1; // Simulate error during cycle
        @(posedge i_wb_err);
        if (o_wb_cyc !== 0 || o_wb_stb !== 0) begin
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle did not terminate cycle");
        end

        // Test case: err_state_active
        @(posedge i_axi_clk);
        i_axi_awvalid = 1;
        i_axi_awid = 6'b000011;
        i_axi_awaddr = 28'h00000008;
        i_axi_awlen = 8'h01;
        i_axi_awsize = 3'b010; // 4 bytes
        i_axi_awburst = 2'b00; // FIXED
        @(posedge o_axi_awready);
        i_axi_wvalid = 1;
        i_axi_wdata = 32'hBAADF00D;
        i_axi_wstrb = 4'b1111;
        i_axi_wlast = 1;
        @(posedge o_axi_wready);
        i_wb_cyc = 1; // Start Wishbone cycle
        i_wb_stb = 1; // Start Wishbone strobe
        i_wb_err = 1; // Simulate error
        @(posedge i_wb_err);
        if (o_axi_bvalid !== 1) begin
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_active did not assert bvalid");
        end

        // Test case: err_state_clear
        @(posedge i_axi_clk);
        i_axi_bready = 1; // Acknowledge the error response
        @(posedge o_axi_bvalid);
        if (o_axi_bresp !== 2'b10) begin // Check for error response
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear did not propagate error response");
        end

        // Final check: Ensure no new transactions started during error state
        @(posedge i_axi_clk);
        i_axi_awvalid = 1;
        if (o_axi_awready !== 0) begin
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] New transaction started during error state");
        end

        // If all checks pass
        $display("PASS: [REQ_WB_ERROR_HANDLING]");
        $finish;
    end

endmodule
