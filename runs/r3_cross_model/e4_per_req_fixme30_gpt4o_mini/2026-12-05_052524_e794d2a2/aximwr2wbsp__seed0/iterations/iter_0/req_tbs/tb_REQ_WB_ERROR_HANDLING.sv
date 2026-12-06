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
        forever #5 i_axi_clk = ~i_axi_clk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Reset DUT
        i_axi_reset_n = 0;
        #10;
        i_axi_reset_n = 1;

        // Test scenarios
        test_wb_err_during_stb();
        test_wb_err_during_cycle();
        test_err_state_active();
        test_err_state_clear();

        $display("PASS: [REQ_WB_ERROR_HANDLING]");
        $finish;
    end

    // Task to test wb_err_during_stb
    task test_wb_err_during_stb();
        // Setup AXI write transaction
        i_axi_awid = 6'b000001;
        i_axi_awaddr = 28'h00000000;
        i_axi_awlen = 8'h01;
        i_axi_awsize = 3'b010; // 4 bytes
        i_axi_awburst = 2'b00; // FIXED
        i_axi_awlock = 1'b0;
        i_axi_awcache = 4'b0000;
        i_axi_awprot = 3'b000;
        i_axi_awqos = 4'b0000;
        i_axi_awvalid = 1;
        i_axi_wdata = 32'hDEADBEEF;
        i_axi_wstrb = 4'b1111;
        i_axi_wlast = 1;
        i_axi_wvalid = 1;

        // Wait for DUT to be ready
        wait(o_axi_awready);
        #10; // Wait for a clock cycle

        // Assert error during strobe
        i_wb_err = 1;
        #10; // Wait for a clock cycle
        i_wb_err = 0;

        // Check if the DUT handled the error correctly
        if (o_wb_cyc || o_wb_stb) begin
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_stb did not terminate cycle/strobe");
        end
    endtask

    // Task to test wb_err_during_cycle
    task test_wb_err_during_cycle();
        // Setup AXI write transaction
        i_axi_awid = 6'b000010;
        i_axi_awaddr = 28'h00000004;
        i_axi_awlen = 8'h01;
        i_axi_awsize = 3'b010; // 4 bytes
        i_axi_awburst = 2'b00; // FIXED
        i_axi_awlock = 1'b0;
        i_axi_awcache = 4'b0000;
        i_axi_awprot = 3'b000;
        i_axi_awqos = 4'b0000;
        i_axi_awvalid = 1;
        i_axi_wdata = 32'hCAFEBABE;
        i_axi_wstrb = 4'b1111;
        i_axi_wlast = 1;
        i_axi_wvalid = 1;

        // Wait for DUT to be ready
        wait(o_axi_awready);
        #10; // Wait for a clock cycle

        // Start Wishbone cycle
        i_wb_cyc = 1;
        i_wb_stb = 1;

        // Assert error during cycle
        i_wb_err = 1;
        #10; // Wait for a clock cycle
        i_wb_err = 0;

        // Check if the DUT handled the error correctly
        if (o_wb_cyc || o_wb_stb) begin
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] wb_err_during_cycle did not terminate cycle/strobe");
        end
    endtask

    // Task to test err_state_active
    task test_err_state_active();
        // Setup AXI write transaction
        i_axi_awid = 6'b000011;
        i_axi_awaddr = 28'h00000008;
        i_axi_awlen = 8'h01;
        i_axi_awsize = 3'b010; // 4 bytes
        i_axi_awburst = 2'b00; // FIXED
        i_axi_awlock = 1'b0;
        i_axi_awcache = 4'b0000;
        i_axi_awprot = 3'b000;
        i_axi_awqos = 4'b0000;
        i_axi_awvalid = 1;
        i_axi_wdata = 32'hBAADF00D;
        i_axi_wstrb = 4'b1111;
        i_axi_wlast = 1;
        i_axi_wvalid = 1;

        // Wait for DUT to be ready
        wait(o_axi_awready);
        #10; // Wait for a clock cycle

        // Start Wishbone cycle
        i_wb_cyc = 1;
        i_wb_stb = 1;

        // Assert error during cycle
        i_wb_err = 1;
        #10; // Wait for a clock cycle

        // Attempt to start a new transaction while in error state
        i_axi_awvalid = 1;
        #10; // Wait for a clock cycle

        // Check if the DUT did not start a new transaction
        if (o_axi_awready) begin
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_active allowed new transaction");
        end

        // Clear error state
        i_wb_err = 0;
        #10; // Wait for a clock cycle
    endtask

    // Task to test err_state_clear
    task test_err_state_clear();
        // Setup AXI write transaction
        i_axi_awid = 6'b000100;
        i_axi_awaddr = 28'h0000000C;
        i_axi_awlen = 8'h01;
        i_axi_awsize = 3'b010; // 4 bytes
        i_axi_awburst = 2'b00; // FIXED
        i_axi_awlock = 1'b0;
        i_axi_awcache = 4'b0000;
        i_axi_awprot = 3'b000;
        i_axi_awqos = 4'b0000;
        i_axi_awvalid = 1;
        i_axi_wdata = 32'hDECADEAD;
        i_axi_wstrb = 4'b1111;
        i_axi_wlast = 1;
        i_axi_wvalid = 1;

        // Wait for DUT to be ready
        wait(o_axi_awready);
        #10; // Wait for a clock cycle

        // Start Wishbone cycle
        i_wb_cyc = 1;
        i_wb_stb = 1;

        // Assert error during cycle
        i_wb_err = 1;
        #10; // Wait for a clock cycle

        // Clear error state
        i_wb_err = 0;
        #10; // Wait for a clock cycle

        // Check if the error state is cleared
        if (o_axi_bvalid && (o_axi_bresp != 2'b00)) begin
            $fatal(1, "FAIL: [REQ_WB_ERROR_HANDLING] err_state_clear did not clear error state correctly");
        end
    endtask

endmodule
