<%@ page import="java.sql.*" %>

<%
    response.setContentType("application/json");
    Connection conn = null;
    PreparedStatement ps = null;
    ResultSet rs = null;

    try {
        // Get DB connection details from context
        ServletContext context = getServletContext();
        String dbuser = context.getInitParameter("dbuser");
        String dbpassword = context.getInitParameter("dbpassword");
        String dburl = context.getInitParameter("dburl");

        Class.forName("oracle.jdbc.driver.OracleDriver");
        conn = DriverManager.getConnection(dburl, dbuser, dbpassword);

        // Get request parameters
        String controlNo = request.getParameter("controlno");
        String leaveType = request.getParameter("leaveType");
        String fromDate = request.getParameter("fromDate"); // yyyy-mm-dd
        String toDate = request.getParameter("toDate");     // yyyy-mm-dd

        // SQL: Get available balance & calculate requested days
        String sql = 
            "SELECT balance, " +
            "       (TO_DATE(?, 'YYYY-MM-DD') - TO_DATE(?, 'YYYY-MM-DD') + 1) AS requested_days " +
            "FROM emp_leave_bal " +
            "WHERE control_no = ? AND leave_type = ?";

        ps = conn.prepareStatement(sql);
        ps.setString(1, toDate);
        ps.setString(2, fromDate);
        ps.setString(3, controlNo);
        ps.setString(4, leaveType);

        rs = ps.executeQuery();

        if (!rs.next()) {
            out.print("{\"flag\":\"error\", \"msg\":\"Leave type not found.\"}");
            return;
        }

        int availableBalance = rs.getInt("balance");
        int requestedDays = rs.getInt("requested_days");

        if (availableBalance <= 0) {
            out.print("{\"flag\":\"fail\", \"msg\":\"No leave balance available.\"}");
        } else if (requestedDays > availableBalance) {
            out.print("{\"flag\":\"fail\", \"msg\":\"Requested days exceed available balance.\"}");
        } else {
            out.print("{\"flag\":\"pass\"}");
        }

    } catch (Exception e) {
        out.print("{\"flag\":\"error\", \"msg\":\"" + e.getMessage() + "\"}");
    } finally {
        if (rs != null) try { rs.close(); } catch (Exception ignored) {}
        if (ps != null) try { ps.close(); } catch (Exception ignored) {}
        if (conn != null) try { conn.close(); } catch (Exception ignored) {}
    }
%>