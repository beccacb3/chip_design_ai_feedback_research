module tb_REQ_HORIZONTAL_SYNC_TIMING;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period
    localparam H_VISIBLE = 640;
    localparam H_FRONT_PORCH = 16;
    localparam H_SYNC_PULSE = 96;
    localparam H_BACK_PORCH = 48;
    localparam H_TOTAL = H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE + H_BACK_PORCH; // 800

    // DUT signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;

    // Instantiate the DUT
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );

    // Clock generation
    initial begin
        clk_50 = 0;
        forever #(CLK_PERIOD / 2) clk_50 = ~clk_50;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset_n = 0;
        SW = 0;
        pixel = 0;
        read_data = 0;

        // Apply reset
        #(CLK_PERIOD) reset_n = 1;
        #(CLK_PERIOD);

        // Check horizontal sync timing
        check_horizontal_sync_timing();

        // End simulation
        $display("PASS: [REQ_HORIZONTAL_SYNC_TIMING]");
        $finish;
    end

    // Task to check horizontal sync timing
    task check_horizontal_sync_timing;
        integer hc;
        reg vsenable;

        // Initialize counters
        hc = 0;
        vsenable = 0;

        // Simulate horizontal line generation
        for (hc = 0; hc < H_TOTAL; hc++) begin
            // Update vsenable at the end of the line
            if (hc == H_TOTAL - 1) begin
                vsenable = 1;
            end else if (hc == H_VISIBLE - 1) begin
                vsenable = 0;
            end

            // Check VGA_HS behavior
            if (hc < H_VISIBLE) begin
                if (VGA_HS !== 1) begin
                    $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high during visible region (hc < 640)");
                end
            end else if (hc >= H_VISIBLE && hc < H_VISIBLE + H_FRONT_PORCH) begin
                if (VGA_HS !== 1) begin
                    $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high during front porch (640 <= hc < 656)");
                end
            end else if (hc >= H_VISIBLE + H_FRONT_PORCH && hc < H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE) begin
                if (VGA_HS !== 0) begin
                    $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be low during sync pulse (656 <= hc < 752)");
                end
            end else if (hc >= H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE && hc < H_TOTAL) begin
                if (VGA_HS !== 1) begin
                    $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high during back porch (752 <= hc < 800)");
                end
            end

            // Wait for the next clock cycle
            #(CLK_PERIOD);
        end

        // Check last back porch count
        if (VGA_HS !== 1) begin
            $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high at the last back porch count (hc = 799)");
        end

        // Reset horizontal counter for next line
        hc = 0;
        #(CLK_PERIOD);
    endtask

endmodule
