module tb_REQ_WB_TRANSACTION_START;

    // Parameters
    localparam C_AXI_ID_WIDTH = 6;
    localparam C_AXI_DATA_WIDTH = 32;
    localparam C_AXI_ADDR_WIDTH = 28;
    localparam AW = 26;
    localparam LGFIFO = 4;

    // DUT Signals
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
        .AW(AW),
        .LGFIFO(LGFIFO)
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

    // Test procedure
    initial begin
        // Reset DUT
        i_axi_reset_n = 0;
        #10;
        i_axi_reset_n = 1;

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

        // Prepare AXI write address
        i_axi_awid = 6'b000001;
        i_axi_awaddr = 28'h00000010; // Non-zero address
        i_axi_awlen = 8'h01; // Burst length of 1
        i_axi_awsize = 3'b010; // 4 bytes
        i_axi_awburst = 2'b00; // Fixed burst
        i_axi_awvalid = 1; // Valid address

        // Wait for DUT to be ready for address
        @(posedge i_axi_clk);
        if (!o_axi_awready) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] DUT not ready for address");
        end

        // Prepare AXI write data
        i_axi_wdata = 32'hDEADBEEF; // Non-zero data
        i_axi_wstrb = 4'b1111; // All bytes valid
        i_axi_wlast = 1; // Last transfer
        i_axi_wvalid = 1; // Valid data

        // Wait for DUT to be ready for data
        @(posedge i_axi_clk);
        if (!o_axi_wready) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] DUT not ready for data");
        end

        // Allow time for DUT to process the inputs
        @(posedge i_axi_clk);
        @(posedge i_axi_clk); // Additional clock cycle for processing

        // Check if Wishbone transaction starts
        if (!o_wb_cyc) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] Wishbone cycle not asserted");
        end
        if (!o_wb_stb) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] Wishbone strobe not asserted");
        end
        if (o_wb_addr == 0) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] Wishbone address is zero");
        end
        if (o_wb_data == 0) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] Wishbone data is zero");
        end

        // Complete the transaction
        i_wb_ack = 1; // Acknowledge the Wishbone transaction
        @(posedge i_axi_clk);
        i_wb_ack = 0; // Clear acknowledge

        // Wait for the DUT to generate the AXI response
        @(posedge i_axi_clk);
        @(posedge i_axi_clk); // Additional clock cycles for response processing

        // Check AXI response
        if (!o_axi_bvalid) begin
            $fatal(1, "FAIL: [REQ_WB_TRANSACTION_START] AXI response not valid");
        end

        // End of test
        $display("PASS: [REQ_WB_TRANSACTION_START]");
        $finish;
    end

endmodule
